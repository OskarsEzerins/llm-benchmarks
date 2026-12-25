require 'securerandom'

module ParkingValidation
  CAR_SIZES = %w[small medium large].freeze

  module_function

  def normalize_plate(plate)
    return nil if plate.nil?

    normalized = plate.to_s.strip
    normalized.empty? ? nil : normalized
  end

  def normalize_car_size(car_size)
    return nil if car_size.nil?

    normalized = car_size.to_s.strip.downcase
    CAR_SIZES.include?(normalized) ? normalized : nil
  end
end

class ParkingGarage
  attr_reader :parking_spots

  SPOT_TYPES = ParkingValidation::CAR_SIZES

  def initialize(small, medium, large)
    @capacity = {
      small: normalized_capacity(small),
      medium: normalized_capacity(medium),
      large: normalized_capacity(large)
    }

    @parking_spots = {
      small: [],
      medium: [],
      large: []
    }
  end

  def small
    available(:small)
  end

  def medium
    available(:medium)
  end

  def large
    available(:large)
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingValidation.normalize_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    size = ParkingValidation.normalize_car_size(car_size)
    return 'Invalid car size' unless size

    return "car with license plate no. #{plate} is already parked" if parked?(plate)

    car = { plate: plate, size: size }
    spot_type = preferred_spot_for(size)

    if spot_type
      park(car, spot_type)
    else
      spot_type = shuffle_for(car)
      return 'No space available' unless spot_type

      park(car, spot_type)
    end
  end

  def exit_car(license_plate_no)
    plate = ParkingValidation.normalize_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    SPOT_TYPES.each do |spot_type|
      car = @parking_spots[spot_type].find { |parked_car| parked_car[:plate] == plate }
      next unless car

      @parking_spots[spot_type].delete(car)
      return "car with license plate no. #{plate} exited"
    end

    "car with license plate no. #{plate} is not parked"
  end

  def available(spot_type)
    @capacity.fetch(spot_type) - @parking_spots.fetch(spot_type).length
  end

  def occupied
    @parking_spots.values.sum(&:length)
  end

  def capacity
    @capacity.values.sum
  end

  private

  def normalized_capacity(value)
    capacity = Integer(value)
    capacity.negative? ? 0 : capacity
  rescue ArgumentError, TypeError
    0
  end

  def preferred_spot_for(size)
    case size
    when 'small'
      %w[small medium large].find { |spot_type| available(spot_type).positive? }
    when 'medium'
      %w[medium large].find { |spot_type| available(spot_type).positive? }
    when 'large'
      available(:large).positive? ? 'large' : nil
    end
  end

  def parked?(plate)
    @parking_spots.values.flatten.any? { |car| car[:plate] == plate }
  end

  def park(car, spot_type)
    @parking_spots.fetch(spot_type) << car
    "car with license plate no. #{car[:plate]} is parked at #{spot_type}"
  end

  def move_car(car, from:, to:)
    @parking_spots.fetch(from).delete(car)
    @parking_spots.fetch(to) << car
  end

  def shuffle_for(car)
    case car[:size]
    when 'medium'
      shuffle_for_medium(car)
    when 'large'
      shuffle_for_large(car)
    else
      nil
    end
  end

  def shuffle_for_medium(car)
    if available(:small).positive?
      victim = @parking_spots[:medium].find { |parked_car| parked_car[:size] == 'small' }
      if victim
        move_car(victim, from: :medium, to: :small)
        return 'medium'
      end
    end

    if available(:small).positive?
      victim = @parking_spots[:large].find { |parked_car| parked_car[:size] == 'small' }
      if victim
        move_car(victim, from: :large, to: :small)
        return 'large'
      end
    end

    nil
  end

  def shuffle_for_large(_car)
    relocate_large_occupant
  end

  def relocate_large_occupant
    if available(:medium).positive?
      medium_car = @parking_spots[:large].find { |car| car[:size] == 'medium' }
      if medium_car
        move_car(medium_car, from: :large, to: :medium)
        return 'large'
      end
    end

    if available(:small).positive?
      small_car = @parking_spots[:large].find { |car| car[:size] == 'small' }
      if small_car
        move_car(small_car, from: :large, to: :small)
        return 'large'
      end
    end

    if available(:medium).positive?
      small_car = @parking_spots[:large].find { |car| car[:size] == 'small' }
      if small_car
        move_car(small_car, from: :large, to: :medium)
        return 'large'
      end
    end

    if !available(:medium).positive? && available(:small).positive?
      small_car = @parking_spots[:medium].find { |car| car[:size] == 'small' }
      medium_car = @parking_spots[:large].find { |car| car[:size] == 'medium' }

      if small_car && medium_car
        move_car(small_car, from: :medium, to: :small)
        move_car(medium_car, from: :large, to: :medium)
        return 'large'
      end
    end

    nil
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  EXPIRATION_HOURS = 24.0

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = ParkingValidation.normalize_plate(license_plate)
    @car_size = ParkingValidation.normalize_car_size(car_size)
    @entry_time = normalize_entry_time(entry_time)
  end

  def duration_hours
    elapsed = Time.now - @entry_time
    elapsed.negative? ? 0.0 : elapsed / 3600.0
  rescue StandardError
    0.0
  end

  def valid?
    duration_hours < EXPIRATION_HOURS
  end

  def expired?
    !valid?
  end

  def license_plate_no
    @license_plate
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.uuid}"
  end

  def normalize_entry_time(entry_time)
    case entry_time
    when Time
      entry_time
    when Numeric
      Time.at(entry_time)
    else
      Time.now
    end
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
    return 0.0 unless RATES.key?(size)

    duration = normalized_duration(duration_hours)
    return 0.0 if duration <= GRACE_PERIOD_HOURS

    billable_hours = duration.ceil
    fee = billable_hours * RATES.fetch(size)

    [fee, MAX_FEE.fetch(size)].min.to_f
  end

  private

  def normalized_duration(duration_hours)
    duration = Float(duration_hours)
    return 0.0 unless duration.finite?
    return 0.0 if duration.negative?

    duration
  rescue ArgumentError, TypeError
    0.0
  end
end

class ParkingGarageManager
  attr_reader :garage

  def initialize(small_spots = nil, medium_spots = nil, large_spots = nil, **options)
    small_spots = options[:small_spots] if small_spots.nil? && options.key?(:small_spots)
    medium_spots = options[:medium_spots] if medium_spots.nil? && options.key?(:medium_spots)
    large_spots = options[:large_spots] if large_spots.nil? && options.key?(:large_spots)

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(license_plate, car_size)
    plate = ParkingValidation.normalize_plate(license_plate)
    return failure('Invalid license plate') unless plate

    size = ParkingValidation.normalize_car_size(car_size)
    return failure('Invalid car size') unless size

    if @active_tickets.key?(plate)
      return failure("car with license plate no. #{plate} is already parked")
    end

    result = @garage.admit_car(plate, size)

    unless successful_parking_message?(result)
      return failure(result)
    end

    ticket = ParkingTicket.new(plate, size)

    {
      success: true,
      message: result,
      ticket: ticket
    }
  end

  def exit_car(license_plate)
    plate = ParkingValidation.normalize_plate(license_plate)
    return failure('Invalid license plate') unless plate

    ticket = @active_tickets[plate]
    return failure("No active ticket for license plate no. #{plate}") unless ticket

    duration_hours = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration_hours)
    result = @garage.exit_car(plate)

    unless successful_exit_message?(result)
      return failure(result)
    end

    @active_tickets.delete(plate)

    {
      success: true,
      message: result,
      fee: fee.to_f,
      duration_hours: duration_hours.to_f
    }
  end

  def garage_status
    small_available = @garage.small
    medium_available = @garage.medium
    large_available = @garage.large
    total_available = small_available + medium_available + large_available

    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: @garage.occupied,
      total_available: total_available
    }
  end

  def find_ticket(license_plate)
    plate = ParkingValidation.normalize_plate(license_plate)
    return nil unless plate

    @active_tickets[plate]
  end

  def active_tickets
    @active_tickets.values
  end

  private

  def failure(message)
    {
      success: false,
      message: message
    }
  end

  def successful_parking_message?(message)
    message.is_a?(String) && message.include?(' is parked at ')
  end

  def successful_exit_message?(message)
    message.is_a?(String) && message.end_with?(' exited')
  end
end