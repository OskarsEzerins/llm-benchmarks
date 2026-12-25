require 'securerandom'

class ParkingGarage
  SPOT_TYPES = %w[small medium large].freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small = capacity(small)
    @medium = capacity(medium)
    @large = capacity(large)
    @parking_spots = {
      small_spot: [],
      medium_spot: [],
      large_spot: []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s
    size = car_size.to_s.strip.downcase

    return 'Invalid license plate' if plate.strip.empty?
    return 'Invalid car size' unless SPOT_TYPES.include?(size)
    return 'Car already parked' if parked?(plate)

    car = { plate: plate, size: size }
    suitable_spots = SPOT_TYPES[SPOT_TYPES.index(size)..-1]
    spot = suitable_spots.find { |type| available(type).positive? }

    return park(car, spot) if spot

    case size
    when 'medium'
      shuffle_medium(car)
    when 'large'
      shuffle_large(car)
    else
      parking_status
    end
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s
    return 'Invalid license plate' if plate.strip.empty?

    SPOT_TYPES.each do |type|
      cars = @parking_spots[spot_key(type)]
      index = cars.index { |car| car[:plate] == plate }
      next unless index

      cars.delete_at(index)
      change_available(type, 1)
      return exit_status(plate)
    end

    exit_status
  end

  def shuffle_medium(car)
    shuffle_car(car, 'medium', %w[medium large])
  end

  def shuffle_large(car)
    shuffle_car(car, 'large', ['large'])
  end

  def parking_status(car = nil, space = nil)
    return 'No space available' unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    plate ? "car with license plate no. #{plate} exited" : 'Car not found'
  end

  private

  def capacity(value)
    [Integer(value), 0].max
  rescue ArgumentError, TypeError, RangeError
    0
  end

  def spot_key(type)
    :"#{type}_spot"
  end

  def available(type)
    instance_variable_get(:"@#{type}")
  end

  def change_available(type, amount)
    instance_variable_set(:"@#{type}", available(type) + amount)
  end

  def parked?(plate)
    @parking_spots.values.any? do |cars|
      cars.any? { |car| car[:plate] == plate }
    end
  end

  def park(car, type)
    @parking_spots[spot_key(type)] << car
    change_available(type, -1)
    parking_status(car, type)
  end

  def shuffle_car(car, expected_size, spot_types)
    return 'Invalid license plate' unless car.is_a?(Hash)

    plate = car[:plate].to_s
    size = car[:size].to_s.strip.downcase
    return 'Invalid license plate' if plate.strip.empty?
    return 'Invalid car size' unless size == expected_size
    return 'Car already parked' if parked?(plate)

    normalized_car = { plate: plate, size: size }
    spot_types.each do |type|
      return park(normalized_car, type) if free_spot(type)
    end

    parking_status
  end

  def free_spot(type)
    return true if available(type).positive?

    current_rank = SPOT_TYPES.index(type)
    @parking_spots[spot_key(type)].each do |car|
      car_rank = SPOT_TYPES.index(car[:size])
      next unless car_rank

      SPOT_TYPES[car_rank...current_rank].each do |destination|
        next unless free_spot(destination)

        @parking_spots[spot_key(type)].delete(car)
        change_available(type, 1)
        @parking_spots[spot_key(destination)] << car
        change_available(destination, -1)
        return true
      end
    end

    false
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :license_plate, :car_size

  alias ticket_id id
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
    duration = duration_hours
    duration >= 0.0 && duration <= 24.0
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

    days, remainder = duration.divmod(24.0)
    partial_day_fee = [remainder.ceil * RATES[size], MAX_FEE[size]].min
    (days * MAX_FEE[size] + partial_day_fee).to_f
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
    normalized_plate = plate.to_s
    normalized_size = size.to_s.strip.downcase
    message = @garage.admit_car(normalized_plate, normalized_size)

    success = ParkingGarage::SPOT_TYPES.any? do |type|
      message == "car with license plate no. #{normalized_plate} is parked at #{type}"
    end

    return { success: false, message: message } unless success

    ticket = ParkingTicket.new(normalized_plate, normalized_size)
    @active_tickets[normalized_plate] = ticket
    { success: true, message: message, ticket: ticket }
  end

  def exit_car(plate)
    normalized_plate = plate.to_s
    ticket = @active_tickets[normalized_plate]
    return { success: false, message: 'Ticket not found' } unless ticket

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(normalized_plate)

    unless message == "car with license plate no. #{normalized_plate} exited"
      return { success: false, message: message }
    end

    @active_tickets.delete(normalized_plate)
    { success: true, message: message, fee: fee, duration_hours: duration }
  end

  def garage_status
    available = @garage.small + @garage.medium + @garage.large
    occupied = @garage.parking_spots.values.inject(0) { |sum, cars| sum + cars.length }

    {
      small_available: @garage.small,
      medium_available: @garage.medium,
      large_available: @garage.large,
      total_occupied: occupied,
      total_available: available
    }
  end

  def find_ticket(plate)
    @active_tickets[plate.to_s]
  end
end