require 'securerandom'
require 'time'

module ParkingValidation
  VALID_CAR_SIZES = %w[small medium large].freeze

  module_function

  def normalize_license_plate(value)
    return nil if value.nil?

    plate = value.to_s.strip
    plate.empty? ? nil : plate
  rescue StandardError
    nil
  end

  def normalize_car_size(value)
    return nil if value.nil?

    size = value.to_s.strip.downcase
    VALID_CAR_SIZES.include?(size) ? size : nil
  rescue StandardError
    nil
  end
end

class ParkingGarage
  attr_reader :parking_spots

  SPOT_TYPES = %i[small medium large].freeze

  def initialize(small, medium, large)
    @capacities = {
      small: normalize_capacity(small),
      medium: normalize_capacity(medium),
      large: normalize_capacity(large)
    }

    @parking_spots = {
      small: [],
      medium: [],
      large: []
    }
  end

  def small
    available_for(:small)
  end

  def medium
    available_for(:medium)
  end

  def large
    available_for(:large)
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingValidation.normalize_license_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    size = ParkingValidation.normalize_car_size(car_size)
    return 'Invalid car size' unless size

    return "car with license plate no. #{plate} is already parked" if car_parked?(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      admit_small(car)
    when 'medium'
      admit_medium(car)
    when 'large'
      admit_large(car)
    end
  end

  def exit_car(license_plate_no)
    plate = ParkingValidation.normalize_license_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    SPOT_TYPES.each do |spot_type|
      car = @parking_spots[spot_type].find { |parked_car| parked_car[:plate] == plate }
      next unless car

      @parking_spots[spot_type].delete(car)
      return exit_status(plate)
    end

    "No car with license plate no. #{plate} found"
  end

  def shuffle_medium(car)
    return parking_status unless available_for?(:small)

    victim = @parking_spots[:medium].find { |parked_car| parked_car[:size] == 'small' }
    destination = :medium

    unless victim
      victim = @parking_spots[:large].find { |parked_car| parked_car[:size] == 'small' }
      destination = :large
    end

    return parking_status unless victim

    relocate(victim, destination, :small)
    park_car(car, destination)
  end

  def shuffle_large(car)
    medium_car = @parking_spots[:large].find do |parked_car|
      parked_car[:size] == 'medium'
    end

    if medium_car && available_for?(:medium)
      relocate(medium_car, :large, :medium)
      return park_car(car, :large)
    end

    small_car = @parking_spots[:large].find do |parked_car|
      parked_car[:size] == 'small'
    end

    if small_car
      if available_for?(:small)
        relocate(small_car, :large, :small)
        return park_car(car, :large)
      elsif available_for?(:medium)
        relocate(small_car, :large, :medium)
        return park_car(car, :large)
      end
    end

    if medium_car && available_for?(:small)
      blocker = @parking_spots[:medium].find do |parked_car|
        parked_car[:size] == 'small'
      end

      if blocker
        relocate(blocker, :medium, :small)
        relocate(medium_car, :large, :medium)
        return park_car(car, :large)
      end
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    return 'No space available' unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    return 'Invalid license plate' unless plate

    "car with license plate no. #{plate} exited"
  end

  private

  def admit_small(car)
    return park_car(car, :small) if available_for?(:small)
    return park_car(car, :medium) if available_for?(:medium)
    return park_car(car, :large) if available_for?(:large)

    parking_status
  end

  def admit_medium(car)
    return park_car(car, :medium) if available_for?(:medium)
    return park_car(car, :large) if available_for?(:large)

    shuffle_medium(car)
  end

  def admit_large(car)
    return park_car(car, :large) if available_for?(:large)

    shuffle_large(car)
  end

  def park_car(car, spot_type)
    @parking_spots[spot_type] << car
    parking_status(car, spot_type)
  end

  def relocate(car, from, to)
    @parking_spots[from].delete(car)
    @parking_spots[to] << car
  end

  def car_parked?(plate)
    SPOT_TYPES.any? do |spot_type|
      @parking_spots[spot_type].any? { |car| car[:plate] == plate }
    end
  end

  def available_for(spot_type)
    [@capacities[spot_type] - @parking_spots[spot_type].length, 0].max
  end

  def available_for?(spot_type)
    available_for(spot_type).positive?
  end

  def normalize_capacity(value)
    capacity = value.respond_to?(:to_i) ? value.to_i : 0
    capacity.negative? ? 0 : capacity
  rescue StandardError
    0
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  EXPIRATION_HOURS = 24.0

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = ParkingValidation.normalize_license_plate(license_plate) || ''
    @car_size = ParkingValidation.normalize_car_size(car_size) || ''
    @entry_time = normalize_entry_time(entry_time)
  end

  def duration_hours
    (Time.now - @entry_time) / 3600.0
  rescue StandardError
    0.0
  end

  def expired?
    duration_hours > EXPIRATION_HOURS
  end

  def valid?
    duration = duration_hours
    duration >= 0.0 && duration <= EXPIRATION_HOURS
  end

  alias license_plate_no license_plate
  alias ticket_id id

  private

  def generate_ticket_id
    "TK-#{SecureRandom.uuid}"
  end

  def normalize_entry_time(value)
    return Time.now if value.nil?
    return value if value.is_a?(Time)
    return value.to_time if value.respond_to?(:to_time)
    return Time.at(value) if value.is_a?(Numeric)

    Time.now
  rescue StandardError
    Time.now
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

  GRACE_PERIOD_HOURS = 0.25

  def calculate_fee(car_size, duration_hours)
    size = ParkingValidation.normalize_car_size(car_size)
    return 0.0 unless size

    duration = normalize_duration(duration_hours)
    return 0.0 unless duration
    return 0.0 if duration <= GRACE_PERIOD_HOURS

    rate = RATES[size]
    maximum = MAX_FEE[size]

    return maximum if duration >= maximum / rate

    [duration.ceil * rate, maximum].min.to_f
  end

  private

  def normalize_duration(value)
    return nil unless value.is_a?(Numeric)

    duration = value.to_f
    return nil unless duration.finite?
    return nil if duration.negative?

    duration
  rescue StandardError
    nil
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots = nil, medium_spots = nil, large_spots = nil, **options)
    small_spots = options[:small_spots] if options.key?(:small_spots)
    medium_spots = options[:medium_spots] if options.key?(:medium_spots)
    large_spots = options[:large_spots] if options.key?(:large_spots)

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    message = @garage.admit_car(plate, size)

    unless message.include?(' is parked at ')
      return { success: false, message: message }
    end

    normalized_plate = ParkingValidation.normalize_license_plate(plate)
    normalized_size = ParkingValidation.normalize_car_size(size)
    ticket = ParkingTicket.new(normalized_plate, normalized_size)
    @active_tickets[normalized_plate] = ticket

    {
      success: true,
      message: message,
      ticket: ticket
    }
  end

  def exit_car(plate)
    normalized_plate = ParkingValidation.normalize_license_plate(plate)
    return { success: false, message: 'Invalid license plate' } unless normalized_plate

    ticket = @active_tickets[normalized_plate]
    unless ticket
      return {
        success: false,
        message: "No active ticket found for license plate no. #{normalized_plate}"
      }
    end

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(normalized_plate)

    @active_tickets.delete(normalized_plate)

    unless message.end_with?(' exited')
      return { success: false, message: message }
    end

    {
      success: true,
      message: message,
      fee: fee.to_f,
      duration_hours: duration.to_f
    }
  end

  def garage_status
    small_available = @garage.small
    medium_available = @garage.medium
    large_available = @garage.large
    total_available = small_available + medium_available + large_available
    total_occupied = @garage.parking_spots.values.sum(&:length)

    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: total_occupied,
      total_available: total_available
    }
  end

  def find_ticket(plate)
    normalized_plate = ParkingValidation.normalize_license_plate(plate)
    return nil unless normalized_plate

    @active_tickets[normalized_plate]
  end
end