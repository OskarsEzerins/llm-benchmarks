require 'securerandom'

class ParkingGarage
  VALID_SIZES = %w[small medium large].freeze
  NO_SPACE_MESSAGE = 'No space available'.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small  = sanitize_count(small)
    @medium = sanitize_count(medium)
    @large  = sanitize_count(large)

    @parking_spots = {
      small_spot:  [],
      medium_spot: [],
      large_spot:  []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    size  = normalize_size(car_size)

    # Invalid input and duplicate plates are rejected with the only
    # failure message the spec defines for admission.
    return parking_status if plate.nil? || size.nil?
    return parking_status if parked?(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small > 0
        park(car, :small_spot)
      elsif @medium > 0
        park(car, :medium_spot)
      elsif @large > 0
        park(car, :large_spot)
      else
        parking_status
      end
    when 'medium'
      if @medium > 0
        park(car, :medium_spot)
      elsif @large > 0
        park(car, :large_spot)
      else
        shuffle_medium(car)
      end
    when 'large'
      if @large > 0
        park(car, :large_spot)
      else
        shuffle_large(car)
      end
    else
      parking_status
    end
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return exit_status if plate.nil?

    small_car  = @parking_spots[:small_spot].find  { |c| c[:plate] == plate }
    medium_car = @parking_spots[:medium_spot].find { |c| c[:plate] == plate }
    large_car  = @parking_spots[:large_spot].find  { |c| c[:plate] == plate }

    if small_car
      @parking_spots[:small_spot].delete(small_car)
      @small += 1
      exit_status(plate)
    elsif medium_car
      @parking_spots[:medium_spot].delete(medium_car)
      @medium += 1
      exit_status(plate)
    elsif large_car
      @parking_spots[:large_spot].delete(large_car)
      @large += 1
      exit_status(plate)
    else
      exit_status
    end
  end

  # Try to free a medium or large spot for a medium car by relocating a small car.
  def shuffle_medium(car)
    if @small > 0
      small_in_medium = @parking_spots[:medium_spot].find { |c| c[:size] == 'small' }
      if small_in_medium
        @parking_spots[:medium_spot].delete(small_in_medium)
        @parking_spots[:small_spot] << small_in_medium
        @small -= 1
        @parking_spots[:medium_spot] << car
        return parking_status(car, 'medium')
      end

      small_in_large = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
      if small_in_large
        @parking_spots[:large_spot].delete(small_in_large)
        @parking_spots[:small_spot] << small_in_large
        @small -= 1
        @parking_spots[:large_spot] << car
        return parking_status(car, 'large')
      end
    end

    parking_status
  end

  # Try to free a large spot for a large car by relocating a smaller car.
  def shuffle_large(car)
    first_medium = @parking_spots[:large_spot].find { |c| c[:size] == 'medium' }
    if first_medium && @medium > 0
      @parking_spots[:large_spot].delete(first_medium)
      @parking_spots[:medium_spot] << first_medium
      @medium -= 1
      @parking_spots[:large_spot] << car
      return parking_status(car, 'large')
    end

    first_small = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
    if first_small
      if @small > 0
        @parking_spots[:large_spot].delete(first_small)
        @parking_spots[:small_spot] << first_small
        @small -= 1
        @parking_spots[:large_spot] << car
        return parking_status(car, 'large')
      elsif @medium > 0
        @parking_spots[:large_spot].delete(first_small)
        @parking_spots[:medium_spot] << first_small
        @medium -= 1
        @parking_spots[:large_spot] << car
        return parking_status(car, 'large')
      end
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      NO_SPACE_MESSAGE
    end
  end

  def exit_status(plate = nil)
    if plate
      "car with license plate no. #{plate} exited"
    else
      'car not found'
    end
  end

  private

  def park(car, spot_key)
    @parking_spots[spot_key] << car
    case spot_key
    when :small_spot
      @small -= 1
      parking_status(car, 'small')
    when :medium_spot
      @medium -= 1
      parking_status(car, 'medium')
    else
      @large -= 1
      parking_status(car, 'large')
    end
  end

  def parked?(plate)
    @parking_spots.values.any? { |cars| cars.any? { |c| c[:plate] == plate } }
  end

  def sanitize_count(value)
    count = begin
      Integer(value)
    rescue ArgumentError, TypeError, FloatDomainError
      value.respond_to?(:to_i) ? value.to_i : 0
    end
    count.negative? ? 0 : count
  rescue StandardError
    0
  end

  def normalize_plate(license_plate_no)
    return nil if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    plate.empty? ? nil : plate
  end

  def normalize_size(car_size)
    return nil if car_size.nil?

    size = car_size.to_s.strip.downcase
    VALID_SIZES.include?(size) ? size : nil
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time.is_a?(Time) ? entry_time : Time.now
  end

  def license
    @license_plate
  end

  def duration_hours
    hours = (Time.now - @entry_time) / 3600.0
    hours.negative? ? 0.0 : hours
  end

  def valid?
    duration_hours <= 24.0
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.uuid}"
  end
end

class ParkingFeeCalculator
  RATES = {
    'small'  => 2.0,
    'medium' => 3.0,
    'large'  => 5.0
  }.freeze

  MAX_FEE = {
    'small'  => 20.0,
    'medium' => 30.0,
    'large'  => 50.0
  }.freeze

  GRACE_PERIOD_HOURS = 0.25

  def calculate_fee(car_size, duration_hours)
    return 0.0 if car_size.nil?

    size = car_size.to_s.strip.downcase
    rate = RATES[size]
    return 0.0 unless rate
    return 0.0 unless duration_hours.is_a?(Numeric)

    duration = duration_hours.to_f
    return 0.0 if duration.nan? || duration.negative?
    return 0.0 if duration <= GRACE_PERIOD_HOURS
    return MAX_FEE[size] if duration.infinite?

    hours = duration.ceil
    total = hours * rate
    [total, MAX_FEE[size]].min.to_f
  rescue StandardError
    0.0
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots, medium_spots, large_spots)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    result = @garage.admit_car(plate, size)

    if result.is_a?(String) && result.start_with?('car with license plate no.') && result.include?('is parked at')
      key    = normalize_plate(plate)
      ticket = ParkingTicket.new(key, size.to_s.strip.downcase)
      @active_tickets[key] = ticket
      { success: true, message: result, ticket: ticket }
    else
      { success: false, message: result.to_s }
    end
  end

  def exit_car(plate)
    key    = normalize_plate(plate)
    ticket = key ? @active_tickets[key] : nil
    return { success: false, message: 'car not found' } unless ticket

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result   = @garage.exit_car(key)

    @active_tickets.delete(key)
    { success: true, message: result, fee: fee.to_f, duration_hours: duration.round(2) }
  end

  def garage_status
    total_available = @garage.small + @garage.medium + @garage.large
    total_occupied  = @garage.parking_spots.values.sum(&:size)

    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   total_occupied,
      total_available:  total_available
    }
  end

  def find_ticket(plate)
    key = normalize_plate(plate)
    key ? @active_tickets[key] : nil
  end

  private

  def normalize_plate(plate)
    return nil if plate.nil?

    key = plate.to_s.strip
    key.empty? ? nil : key
  end
end