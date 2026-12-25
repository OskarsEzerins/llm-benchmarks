require 'securerandom'

module ParkingValidation
  VALID_CAR_SIZES = %w[small medium large].freeze

  class << self
    def normalize_license_plate(value)
      value.to_s.strip
    rescue StandardError
      ''
    end

    def valid_license_plate?(value)
      !normalize_license_plate(value).empty?
    end

    def normalize_car_size(value)
      return nil unless value.is_a?(String)

      normalized = value.strip.downcase
      VALID_CAR_SIZES.include?(normalized) ? normalized : nil
    rescue StandardError
      nil
    end

    def stringify_car_size(value)
      value.to_s.strip.downcase
    rescue StandardError
      ''
    end
  end
end

class ParkingGarage
  SPOT_TYPES = %w[small medium large].freeze
  SPOT_KEYS = {
    'small' => :small_spot,
    'medium' => :medium_spot,
    'large' => :large_spot
  }.freeze

  NO_SPACE_MESSAGE = 'No space available'.freeze
  INVALID_LICENSE_PLATE_MESSAGE = 'Invalid license plate'.freeze
  INVALID_CAR_SIZE_MESSAGE = 'Invalid car size'.freeze

  attr_reader :parking_spots, :capacities

  def initialize(small, medium, large)
    @capacities = {
      small_spot: normalize_capacity(small),
      medium_spot: normalize_capacity(medium),
      large_spot: normalize_capacity(large)
    }.freeze

    @parking_spots = {
      small_spot: [],
      medium_spot: [],
      large_spot: []
    }
  end

  def small
    available_spots('small')
  end

  def medium
    available_spots('medium')
  end

  def large
    available_spots('large')
  end

  def total_capacity
    @capacities.values.sum
  end

  def total_occupied
    SPOT_TYPES.sum { |type| @parking_spots[SPOT_KEYS[type]].length }
  end

  def total_available
    SPOT_TYPES.sum { |type| available_spots(type) }
  end

  def available_spots(spot_type)
    key = SPOT_KEYS[spot_type.to_s]
    return 0 unless key

    [@capacities[key] - @parking_spots[key].length, 0].max
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingValidation.normalize_license_plate(license_plate_no)
    return INVALID_LICENSE_PLATE_MESSAGE unless ParkingValidation.valid_license_plate?(plate)

    size = ParkingValidation.normalize_car_size(car_size)
    return INVALID_CAR_SIZE_MESSAGE unless size

    return duplicate_message(plate) if find_car(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      spot_type = %w[small medium large].find { |type| available_spots(type).positive? }
      spot_type ? park(car, spot_type) : NO_SPACE_MESSAGE
    when 'medium'
      spot_type = %w[medium large].find { |type| available_spots(type).positive? }
      spot_type ? park(car, spot_type) : shuffle_medium(car)
    when 'large'
      available_spots('large').positive? ? park(car, 'large') : shuffle_large(car)
    end
  end

  def exit_car(license_plate_no)
    plate = ParkingValidation.normalize_license_plate(license_plate_no)
    return INVALID_LICENSE_PLATE_MESSAGE unless ParkingValidation.valid_license_plate?(plate)

    car, spot_type = locate_car(plate)
    return not_found_message(plate) unless car

    @parking_spots[SPOT_KEYS[spot_type]].delete(car)
    exit_status(plate)
  end

  def find_car(license_plate_no)
    locate_car(license_plate_no)&.first
  end

  def car_parked?(license_plate_no)
    !find_car(license_plate_no).nil?
  end

  def location_of(license_plate_no)
    locate_car(license_plate_no)&.last
  end

  def shuffle_medium(car)
    normalized_car, error = normalize_car_record(car)
    return error if error

    return NO_SPACE_MESSAGE unless available_spots('small').positive?

    victim = first_car_of_size('medium', 'small')
    from_type = 'medium'

    unless victim
      victim = first_car_of_size('large', 'small')
      from_type = 'large'
    end

    return NO_SPACE_MESSAGE unless victim

    move_car(victim, from_type, 'small')
    park(normalized_car, from_type)
  end

  def shuffle_large(car)
    normalized_car, error = normalize_car_record(car)
    return error if error

    medium_car = first_car_of_size('large', 'medium')
    small_car = first_car_of_size('large', 'small')

    if medium_car && available_spots('medium').positive?
      move_car(medium_car, 'large', 'medium')
      return park(normalized_car, 'large')
    end

    if small_car && available_spots('small').positive?
      move_car(small_car, 'large', 'small')
      return park(normalized_car, 'large')
    end

    if small_car && available_spots('medium').positive?
      move_car(small_car, 'large', 'medium')
      return park(normalized_car, 'large')
    end

    if available_spots('small').positive?
      small_in_medium = first_car_of_size('medium', 'small')

      if small_in_medium && medium_car
        move_car(small_in_medium, 'medium', 'small')
        move_car(medium_car, 'large', 'medium')
        return park(normalized_car, 'large')
      end
    end

    NO_SPACE_MESSAGE
  end

  def parking_status(car = nil, space = nil)
    return NO_SPACE_MESSAGE unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    normalized_plate = ParkingValidation.normalize_license_plate(plate)
    return INVALID_LICENSE_PLATE_MESSAGE unless ParkingValidation.valid_license_plate?(normalized_plate)

    "car with license plate no. #{normalized_plate} exited"
  end

  private

  def normalize_capacity(value)
    capacity = value.to_i
    capacity.negative? ? 0 : capacity
  rescue StandardError
    0
  end

  def normalize_car_record(car)
    return [nil, INVALID_CAR_SIZE_MESSAGE] unless car.is_a?(Hash)

    plate = ParkingValidation.normalize_license_plate(car[:plate])
    return [nil, INVALID_LICENSE_PLATE_MESSAGE] unless ParkingValidation.valid_license_plate?(plate)

    size = ParkingValidation.normalize_car_size(car[:size])
    return [nil, INVALID_CAR_SIZE_MESSAGE] unless size

    [{ plate: plate, size: size }, nil]
  end

  def locate_car(license_plate_no)
    plate = ParkingValidation.normalize_license_plate(license_plate_no)
    return nil unless ParkingValidation.valid_license_plate?(plate)

    SPOT_TYPES.each do |spot_type|
      car = @parking_spots[SPOT_KEYS[spot_type]].find { |entry| entry[:plate] == plate }
      return [car, spot_type] if car
    end

    nil
  end

  def first_car_of_size(spot_type, car_size)
    @parking_spots[SPOT_KEYS[spot_type]].find { |car| car[:size] == car_size }
  end

  def move_car(car, from_type, to_type)
    @parking_spots[SPOT_KEYS[from_type]].delete(car)
    @parking_spots[SPOT_KEYS[to_type]] << car
  end

  def park(car, spot_type)
    @parking_spots[SPOT_KEYS[spot_type]] << car
    parking_status(car, spot_type)
  end

  def duplicate_message(plate)
    "car with license plate no. #{plate} is already parked"
  end

  def not_found_message(plate)
    "car with license plate no. #{plate} not found"
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = ParkingValidation.normalize_license_plate(license_plate)
    @license = @license_plate
    @car_size = ParkingValidation.normalize_car_size(car_size) ||
                ParkingValidation.stringify_car_size(car_size)
    @entry_time = normalize_entry_time(entry_time)
  end

  def license_plate_no
    @license_plate
  end

  def license
    @license_plate
  end

  def duration_hours
    elapsed_seconds = Time.now - @entry_time
    elapsed_seconds = 0.0 if elapsed_seconds.negative?
    elapsed_seconds / 3600.0
  end

  def valid?
    duration_hours < 24.0
  end

  def expired?
    !valid?
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.uuid}"
  end

  def normalize_entry_time(value)
    return value if value.is_a?(Time)
    return Time.at(value) if value.is_a?(Numeric) && !value.is_a?(Complex)

    if value.respond_to?(:to_time)
      converted = value.to_time
      return converted if converted.is_a?(Time)
    end

    Time.now
  rescue StandardError
    Time.now
  end
end

class ParkingFeeCalculator
  RATES = {
    small: 2.0,
    medium: 3.0,
    large: 5.0
  }.freeze

  MAX_FEE = {
    'small' => 20.0,
    'medium' => 30.0,
    'large' => 50.0
  }.freeze

  GRACE_PERIOD_HOURS = 0.25

  def calculate_fee(car_size, duration_hours)
    size = ParkingValidation.normalize_car_size(car_size)
    return 0.0 unless size

    duration = normalize_duration(duration_hours)
    return 0.0 unless duration

    billable_duration = duration - GRACE_PERIOD_HOURS
    return 0.0 if billable_duration <= 0.0

    rate = RATES[size.to_sym]
    maximum = MAX_FEE[size]

    return maximum if billable_duration >= maximum / rate

    hours = billable_duration.ceil
    [hours * rate, maximum].min.to_f
  rescue StandardError
    0.0
  end

  private

  def normalize_duration(duration_hours)
    return nil unless duration_hours.is_a?(Numeric)
    return nil if duration_hours.is_a?(Complex)

    duration = duration_hours.to_f
    return nil unless duration.finite?
    return nil if duration.negative?

    duration
  rescue StandardError
    nil
  end
end

class ParkingGarageManager
  SUCCESSFUL_PARKING_PATTERN = / is parked at (?:small|medium|large)\z/.freeze

  attr_reader :garage, :fee_calculator

  def initialize(small_spots = nil, medium_spots = nil, large_spots = nil, **options)
    if small_spots.is_a?(Hash) && options.empty? && medium_spots.nil? && large_spots.nil?
      options = small_spots
      small_spots = nil
    end

    small_value = option_value(options, :small_spots, :small, small_spots)
    medium_value = option_value(options, :medium_spots, :medium, medium_spots)
    large_value = option_value(options, :large_spots, :large, large_spots)

    @garage = ParkingGarage.new(small_value, medium_value, large_value)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size, entry_time = nil, **options)
    normalized_plate = ParkingValidation.normalize_license_plate(plate)
    unless ParkingValidation.valid_license_plate?(normalized_plate)
      return failure(ParkingGarage::INVALID_LICENSE_PLATE_MESSAGE)
    end

    normalized_size = ParkingValidation.normalize_car_size(size)
    return failure(ParkingGarage::INVALID_CAR_SIZE_MESSAGE) unless normalized_size

    if @active_tickets.key?(normalized_plate)
      return failure("car with license plate no. #{normalized_plate} is already parked")
    end

    message = @garage.admit_car(normalized_plate, normalized_size)

    unless SUCCESSFUL_PARKING_PATTERN.match?(message)
      return failure(message)
    end

    entry_time = options[:entry_time] if options.key?(:entry_time)
    entry_time ||= Time.now

    ticket = ParkingTicket.new(normalized_plate, normalized_size, entry_time)
    @active_tickets[normalized_plate] = ticket

    {
      success: true,
      message: message,
      ticket: ticket
    }
  end

  def exit_car(plate)
    normalized_plate = ParkingValidation.normalize_license_plate(plate)
    unless ParkingValidation.valid_license_plate?(normalized_plate)
      return failure(ParkingGarage::INVALID_LICENSE_PLATE_MESSAGE)
    end

    ticket = @active_tickets[normalized_plate]
    return failure(not_found_message(normalized_plate)) unless ticket
    return failure(not_found_message(normalized_plate)) unless @garage.car_parked?(normalized_plate)

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(normalized_plate)

    unless message == @garage.exit_status(normalized_plate)
      return failure(not_found_message(normalized_plate))
    end

    @active_tickets.delete(normalized_plate)

    {
      success: true,
      message: message,
      fee: fee.to_f,
      duration_hours: duration.to_f
    }
  end

  def garage_status
    {
      small_available: @garage.small,
      medium_available: @garage.medium,
      large_available: @garage.large,
      total_occupied: @garage.total_occupied,
      total_available: @garage.total_available
    }
  end

  def find_ticket(plate)
    normalized_plate = ParkingValidation.normalize_license_plate(plate)
    return nil unless ParkingValidation.valid_license_plate?(normalized_plate)

    @active_tickets[normalized_plate]
  end

  def active_tickets
    @active_tickets.dup
  end

  def active_ticket_count
    @active_tickets.size
  end

  private

  def option_value(options, primary_key, secondary_key, fallback)
    return options[primary_key] if options.key?(primary_key)
    return options[secondary_key] if options.key?(secondary_key)

    fallback
  end

  def failure(message)
    {
      success: false,
      message: message
    }
  end

  def not_found_message(plate)
    "car with license plate no. #{plate} not found"
  end
end