require 'securerandom'

module ParkingInput
  SIZES = %w[small medium large].map(&:freeze).freeze

  def self.license_plate(value)
    return nil if value.nil?

    plate = value.to_s
    plate.strip.empty? ? nil : plate
  end

  def self.car_size(value)
    return nil unless value.is_a?(String)

    size = value.downcase
    SIZES.find { |supported| supported == size }
  end
end

class ParkingGarage
  SPOT_KEYS = {
    'small' => :small_spot,
    'medium' => :medium_spot,
    'large' => :large_spot
  }.freeze

  attr_reader :parking_spots

  def initialize(small, medium, large)
    @capacity = {
      small_spot: [small.to_i, 0].max,
      medium_spot: [medium.to_i, 0].max,
      large_spot: [large.to_i, 0].max
    }.freeze

    @parking_spots = {
      small_spot: [],
      medium_spot: [],
      large_spot: []
    }
  end

  def small
    available(:small_spot)
  end

  def medium
    available(:medium_spot)
  end

  def large
    available(:large_spot)
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingInput.license_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    size = ParkingInput.car_size(car_size)
    return 'Invalid car size' unless size

    if @parking_spots.values.any? { |cars| cars.any? { |car| car[:plate] == plate } }
      return "car with license plate no. #{plate} is already parked"
    end

    eligible_sizes = ParkingInput::SIZES.drop(ParkingInput::SIZES.index(size))
    spot_size = eligible_sizes.find { |candidate| available(SPOT_KEYS.fetch(candidate)).positive? }
    spot_size ||= eligible_sizes.find { |candidate| make_room(candidate) }
    return parking_status unless spot_size

    car = { plate: plate.dup.freeze, size: size }
    @parking_spots.fetch(SPOT_KEYS.fetch(spot_size)) << car
    parking_status(car, spot_size)
  end

  def exit_car(license_plate_no)
    plate = ParkingInput.license_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    @parking_spots.each_value do |cars|
      index = cars.index { |car| car[:plate] == plate }
      next if index.nil?

      cars.delete_at(index)
      return exit_status(plate)
    end

    exit_status
  end

  def parking_status(car = nil, space = nil)
    return 'No space available' unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    return 'Car not found' unless plate

    "car with license plate no. #{plate} exited"
  end

  private

  def available(key)
    @capacity.fetch(key) - @parking_spots.fetch(key).length
  end

  def make_room(spot_size)
    key = SPOT_KEYS.fetch(spot_size)
    return true if available(key).positive?

    sizes = ParkingInput::SIZES
    spot_index = sizes.index(spot_size)
    occupants = @parking_spots.fetch(key)

    occupants.each_with_index do |car, index|
      first_eligible = sizes.index(car[:size])

      # Only move to smaller compatible spots, so recursive moves cannot cycle.
      sizes[first_eligible...spot_index].each do |destination|
        next unless make_room(destination)

        @parking_spots.fetch(SPOT_KEYS.fetch(destination)) << occupants.delete_at(index)
        return true
      end
    end

    false
  end
end

class ParkingTicket
  attr_reader :id, :license_plate, :entry_time, :car_size
  alias_method :license_plate_no, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id.freeze
    @license_plate = ParkingInput.license_plate(license_plate)&.dup&.freeze
    @car_size = ParkingInput.car_size(car_size)
    @entry_time = entry_time
  end

  def duration_hours
    (Time.now - entry_time) / 3600.0
  end

  def valid?
    return false unless license_plate && car_size

    hours = duration_hours
    hours >= 0.0 && hours < 24.0
  end

  private

  def generate_ticket_id
    SecureRandom.uuid
  end
end

class ParkingFeeCalculator
  GRACE_HOURS = 0.25

  RATES = {
    'small' => 2.0,
    'medium' => 3.0,
    'large' => 5.0
  }.freeze

  MAX_FEE = {
    'small' => 20.0,
    'medium' => 30.0,
    'large' => 50.0
  }.freeze

  def calculate_fee(car_size, duration_hours)
    size = ParkingInput.car_size(car_size)
    return 0.0 unless size

    duration = Float(duration_hours)
    return 0.0 unless duration.finite? && duration > GRACE_HOURS

    billable_hours = (duration - GRACE_HOURS).ceil
    [billable_hours * RATES.fetch(size), MAX_FEE.fetch(size)].min
  rescue ArgumentError, TypeError, RangeError
    0.0
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    plate = ParkingInput.license_plate(plate)
    size = ParkingInput.car_size(size)
    message = @garage.admit_car(plate, size)

    unless message.match?(/ is parked at (?:small|medium|large)\z/)
      return { success: false, message: message }
    end

    ticket = ParkingTicket.new(plate, size)
    @active_tickets[ticket.license_plate] = ticket
    { success: true, message: message, ticket: ticket }
  end

  def exit_car(plate)
    plate = ParkingInput.license_plate(plate)
    return { success: false, message: 'Invalid license plate' } unless plate

    ticket = @active_tickets[plate]
    return { success: false, message: 'Car not found' } unless ticket

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(plate)
    return { success: false, message: message } unless message == @garage.exit_status(plate)

    @active_tickets.delete(plate)
    { success: true, message: message, fee: fee, duration_hours: duration }
  end

  def garage_status
    small_available = @garage.small
    medium_available = @garage.medium
    large_available = @garage.large

    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: @garage.parking_spots.values.sum(&:length),
      total_available: small_available + medium_available + large_available
    }
  end

  def find_ticket(plate)
    @active_tickets[ParkingInput.license_plate(plate)]
  end
end