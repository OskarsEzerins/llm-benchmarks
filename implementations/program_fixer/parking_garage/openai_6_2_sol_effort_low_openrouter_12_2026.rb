require 'securerandom'

module ParkingInput
  SIZES = %w[small medium large].freeze

  def self.plate(value)
    value.to_s.strip
  end

  def self.size(value)
    return unless value.is_a?(String)

    normalized = value.strip.downcase
    normalized if SIZES.include?(normalized)
  end
end

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small, @medium, @large = [small, medium, large].map do |capacity|
      [Integer(capacity, exception: false).to_i, 0].max
    end
    @parking_spots = { small_spot: [], medium_spot: [], large_spot: [] }
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingInput.plate(license_plate_no)
    size = ParkingInput.size(car_size)
    return 'Invalid license plate' if plate.empty?
    return 'Invalid car size' unless size
    return 'Car is already parked' if find_spot(plate)

    car = { plate: plate, size: size }
    eligible = ParkingInput::SIZES.drop(ParkingInput::SIZES.index(size))
    spot = eligible.find { |type| public_send(type).positive? }
    return park(car, spot) if spot

    case size
    when 'medium' then shuffle_medium(car)
    when 'large' then shuffle_large(car)
    else parking_status
    end
  end

  def exit_car(license_plate_no)
    plate = ParkingInput.plate(license_plate_no)
    spot = find_spot(plate)
    return exit_status unless spot

    occupants(spot).reject! { |car| car[:plate] == plate }
    adjust_available(spot, 1)
    exit_status(plate)
  end

  def shuffle_medium(car)
    %w[medium large].each do |spot|
      return park(car, spot) if make_room(spot)
    end
    parking_status
  end

  def shuffle_large(car)
    return park(car, 'large') if make_room('large')

    parking_status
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

  def occupants(spot)
    @parking_spots.fetch(:"#{spot}_spot")
  end

  def find_spot(plate)
    ParkingInput::SIZES.find do |spot|
      occupants(spot).any? { |car| car[:plate] == plate }
    end
  end

  def adjust_available(spot, change)
    instance_variable_set(:"@#{spot}", public_send(spot) + change)
  end

  def park(car, spot)
    occupants(spot) << car
    adjust_available(spot, -1)
    parking_status(car, spot)
  end

  def make_room(spot)
    return true if public_send(spot).positive?

    sizes = ParkingInput::SIZES
    smaller_spots = sizes.take(sizes.index(spot))
    occupants(spot).each do |car|
      smaller_spots.drop(sizes.index(car[:size])).each do |destination|
        next unless make_room(destination)

        occupants(spot).delete(car)
        adjust_available(spot, 1)
        park(car, destination)
        return true
      end
    end
    false
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate
  alias license_plate_no license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = SecureRandom.uuid
    @license_plate = ParkingInput.plate(license_plate).freeze
    @car_size = ParkingInput.size(car_size)
    @entry_time = entry_time
  end

  def duration_hours
    (Time.now - @entry_time) / 3600.0
  end

  def valid?
    !@license_plate.empty? && !@car_size.nil? &&
      duration_hours >= 0.0 && duration_hours < 24.0
  end
end

class ParkingFeeCalculator
  RATES = { 'small' => 2.0, 'medium' => 3.0, 'large' => 5.0 }.freeze
  MAX_FEE = { 'small' => 20.0, 'medium' => 30.0, 'large' => 50.0 }.freeze

  def calculate_fee(car_size, duration_hours)
    size = ParkingInput.size(car_size)
    return 0.0 unless size && duration_hours.is_a?(Numeric) && duration_hours.real?

    hours = duration_hours.to_f
    return 0.0 unless hours.finite? && hours > 0.25

    [hours.ceil * RATES.fetch(size), MAX_FEE.fetch(size)].min
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    plate = ParkingInput.plate(plate)
    size = ParkingInput.size(size)
    message = @garage.admit_car(plate, size)
    unless message.start_with?('car with license plate no. ')
      return { success: false, message: message }
    end

    ticket = ParkingTicket.new(plate, size)
    @active_tickets[plate] = ticket
    { success: true, message: message, ticket: ticket }
  end

  def exit_car(plate)
    plate = ParkingInput.plate(plate)
    ticket = find_ticket(plate)
    return { success: false, message: 'Ticket not found' } unless ticket

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(plate)
    unless message == @garage.exit_status(plate)
      return { success: false, message: message }
    end

    @active_tickets.delete(plate)
    { success: true, message: message, fee: fee, duration_hours: duration }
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
    @active_tickets[ParkingInput.plate(plate)]
  end
end