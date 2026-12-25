require 'securerandom'

class ParkingGarage
  SPOT_TYPES = %w[small medium large].freeze
  COMPATIBLE_SPOTS = {
    'small' => %w[small medium large].freeze,
    'medium' => %w[medium large].freeze,
    'large' => %w[large].freeze
  }.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small = normalize_capacity(small)
    @medium = normalize_capacity(medium)
    @large = normalize_capacity(large)
    @parking_spots = {
      small_spot: [],
      medium_spot: [],
      large_spot: []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    size = normalize_size(car_size)

    return 'Invalid license plate' unless plate
    return 'Invalid car size' unless COMPATIBLE_SPOTS.key?(size)
    return 'Car already parked' if parked?(plate)

    car = { plate: plate, size: size }

    # Prefer an immediately available spot before moving other cars.
    spot = COMPATIBLE_SPOTS[size].find { |type| available(type).positive? }
    spot ||= COMPATIBLE_SPOTS[size].find { |type| make_space(type) }

    return 'No space available' unless spot

    place_car(car, spot)
    parking_status(car, spot)
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    SPOT_TYPES.each do |type|
      cars = @parking_spots[spot_key(type)]
      index = cars.index { |car| car[:plate] == plate }
      next unless index

      cars.delete_at(index)
      change_available(type, 1)
      return exit_status(plate)
    end

    'Car not found'
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      'No space available'
    end
  end

  def exit_status(plate = nil)
    plate ? "car with license plate no. #{plate} exited" : 'Car not found'
  end

  private

  def normalize_capacity(value)
    [Integer(value), 0].max
  rescue ArgumentError, TypeError, RangeError
    0
  end

  def normalize_plate(value)
    return nil if value.nil?

    plate = value.to_s
    plate.strip.empty? ? nil : plate
  end

  def normalize_size(value)
    value.to_s.strip.downcase
  end

  def spot_key(type)
    :"#{type}_spot"
  end

  def available(type)
    instance_variable_get(:"@#{type}")
  end

  def change_available(type, amount)
    variable = :"@#{type}"
    instance_variable_set(variable, instance_variable_get(variable) + amount)
  end

  def parked?(plate)
    @parking_spots.values.any? do |cars|
      cars.any? { |car| car[:plate] == plate }
    end
  end

  def place_car(car, type)
    @parking_spots[spot_key(type)] << car
    change_available(type, -1)
  end

  # Move an occupant into a smaller compatible spot, recursively if needed.
  def make_space(type)
    return true if available(type).positive?

    @parking_spots[spot_key(type)].each do |car|
      current_index = SPOT_TYPES.index(type)
      destinations = COMPATIBLE_SPOTS[car[:size]].select do |destination|
        SPOT_TYPES.index(destination) < current_index
      end

      destinations.each do |destination|
        next unless make_space(destination)

        @parking_spots[spot_key(type)].delete(car)
        change_available(type, 1)
        place_car(car, destination)
        return true
      end
    end

    false
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :license_plate, :car_size

  alias license_plate_no license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = SecureRandom.uuid
    @license_plate = license_plate.to_s
    @car_size = car_size.to_s.strip.downcase
    @entry_time = entry_time
  end

  def duration_hours
    (Time.now - @entry_time) / 3600.0
  end

  def valid?
    duration_hours <= 24.0
  end
end

class ParkingFeeCalculator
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
    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)

    begin
      duration = Float(duration_hours)
    rescue ArgumentError, TypeError, RangeError
      return 0.0
    end

    return 0.0 unless duration.finite? && duration >= 0.0
    return 0.0 if duration <= 0.25

    days, remaining_hours = duration.divmod(24.0)
    daily_charge = days * MAX_FEE[size]
    remaining_charge = [remaining_hours.ceil * RATES[size], MAX_FEE[size]].min

    (daily_charge + remaining_charge).to_f
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots = nil, medium_spots = nil, large_spots = nil, **options)
    small_spots = options.fetch(:small_spots, small_spots)
    medium_spots = options.fetch(:medium_spots, medium_spots)
    large_spots = options.fetch(:large_spots, large_spots)

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    message = @garage.admit_car(plate, size)
    normalized_plate = plate.to_s

    success_messages = ParkingGarage::SPOT_TYPES.map do |spot|
      "car with license plate no. #{normalized_plate} is parked at #{spot}"
    end

    return { success: false, message: message } unless success_messages.include?(message)

    ticket = ParkingTicket.new(normalized_plate, size)
    @active_tickets[normalized_plate] = ticket
    { success: true, message: message, ticket: ticket }
  end

  def exit_car(plate)
    return { success: false, message: 'Invalid license plate' } if plate.nil? || plate.to_s.strip.empty?

    normalized_plate = plate.to_s
    ticket = @active_tickets[normalized_plate]
    return { success: false, message: 'Car not found' } unless ticket

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(normalized_plate)

    unless message == "car with license plate no. #{normalized_plate} exited"
      return { success: false, message: message }
    end

    @active_tickets.delete(normalized_plate)
    {
      success: true,
      message: message,
      fee: fee,
      duration_hours: duration
    }
  end

  def garage_status
    {
      small_available: @garage.small,
      medium_available: @garage.medium,
      large_available: @garage.large,
      total_occupied: @garage.parking_spots.values.sum(&:length),
      total_available: @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(plate)
    return nil if plate.nil? || plate.to_s.strip.empty?

    @active_tickets[plate.to_s]
  end
end