require 'securerandom'

class ParkingGarage
  VALID_SIZES = %w[small medium large].freeze
  SPOTS       = %i[small medium large].freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small = 0, medium = 0, large = 0)
    @small  = normalize_count(small)
    @medium = normalize_count(medium)
    @large  = normalize_count(large)

    @parking_spots = {
      small:  [],
      medium: [],
      large:  []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    size  = normalize_size(car_size)

    return 'No space available' if plate.nil? || size.nil?
    return "car with license plate no. #{plate} is already parked" if find_car(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      %i[small medium large].each do |spot|
        return park(car, spot) if available?(spot)
      end
      'No space available'
    when 'medium'
      %i[medium large].each do |spot|
        return park(car, spot) if available?(spot)
      end
      shuffle_medium(car)
    when 'large'
      return park(car, :large) if available?(:large)
      shuffle_large(car)
    else
      'No space available'
    end
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return 'No car found' if plate.nil?

    SPOTS.each do |spot|
      car = @parking_spots[spot].find { |c| c[:plate] == plate }
      next unless car

      @parking_spots[spot].delete(car)
      change_count(spot, 1)
      return exit_status(plate)
    end

    "car with license plate no. #{plate} not found"
  end

  def find_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return nil if plate.nil?

    SPOTS.each do |spot|
      car = @parking_spots[spot].find { |c| c[:plate] == plate }
      return car if car
    end
    nil
  end

  def total_occupied
    SPOTS.inject(0) { |sum, spot| sum + @parking_spots[spot].size }
  end

  def total_available
    @small + @medium + @large
  end

  def shuffle_medium(car)
    return 'No space available' unless @small.positive?

    %i[medium large].each do |spot|
      victim = @parking_spots[spot].find { |c| c[:size] == 'small' }
      next unless victim

      move(victim, spot, :small)
      return park(car, spot)
    end

    'No space available'
  end

  def shuffle_large(car)
    @parking_spots[:large].dup.each do |victim|
      target =
        case victim[:size]
        when 'medium'
          @medium.positive? ? :medium : nil
        when 'small'
          if @small.positive?
            :small
          elsif @medium.positive?
            :medium
          end
        end

      next unless target

      move(victim, :large, target)
      return park(car, :large)
    end

    'No space available'
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      'No space available'
    end
  end

  def exit_status(plate = nil)
    plate ? "car with license plate no. #{plate} exited" : 'No car found'
  end

  private

  def park(car, spot)
    @parking_spots[spot] << car
    change_count(spot, -1)
    parking_status(car, spot.to_s)
  end

  def move(car, from, to)
    @parking_spots[from].delete(car)
    change_count(from, 1)
    @parking_spots[to] << car
    change_count(to, -1)
  end

  def available?(spot)
    count(spot).positive?
  end

  def count(spot)
    case spot
    when :small  then @small
    when :medium then @medium
    when :large  then @large
    else 0
    end
  end

  def change_count(spot, delta)
    case spot
    when :small  then @small  = [@small + delta, 0].max
    when :medium then @medium = [@medium + delta, 0].max
    when :large  then @large  = [@large + delta, 0].max
    end
  end

  def normalize_count(value)
    number = value.to_i
    number.negative? ? 0 : number
  rescue StandardError
    0
  end

  def normalize_plate(plate)
    return nil if plate.nil?

    string = plate.to_s.strip
    string.empty? ? nil : string
  end

  def normalize_size(size)
    return nil if size.nil?

    string = size.to_s.strip.downcase
    VALID_SIZES.include?(string) ? string : nil
  end
end

class ParkingTicket
  HOURS_IN_DAY  = 24
  EXPIRY_HOURS  = 24.0

  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.nil? ? '' : license_plate.to_s.strip
    @car_size      = car_size.nil? ? '' : car_size.to_s.strip.downcase
    @entry_time    = entry_time.is_a?(Time) ? entry_time : Time.now
  end

  alias license_plate_no license_plate

  def duration_hours(exit_time = Time.now)
    exit_time = Time.now unless exit_time.is_a?(Time)
    (exit_time - @entry_time) / 3600.0
  end

  def valid?
    duration_hours <= EXPIRY_HOURS
  end

  def expired?
    !valid?
  end

  def to_h
    {
      id: @id,
      license_plate: @license_plate,
      car_size: @car_size,
      entry_time: @entry_time,
      duration_hours: duration_hours,
      valid: valid?
    }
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

  GRACE_PERIOD = 0.25
  VALID_SIZES  = %w[small medium large].freeze

  def calculate_fee(car_size, duration_hours)
    size = normalize_size(car_size)
    return 0.0 unless size

    duration = normalize_duration(duration_hours)
    return 0.0 if duration.nil? || duration <= GRACE_PERIOD

    hours = duration.ceil
    total = hours * RATES[size]
    [total, MAX_FEE[size]].min.to_f
  end

  def rate_for(car_size)
    size = normalize_size(car_size)
    size ? RATES[size].to_f : 0.0
  end

  def max_fee_for(car_size)
    size = normalize_size(car_size)
    size ? MAX_FEE[size].to_f : 0.0
  end

  private

  def normalize_size(size)
    return nil if size.nil?

    string = size.to_s.strip.downcase
    VALID_SIZES.include?(string) ? string : nil
  end

  def normalize_duration(value)
    number =
      case value
      when Numeric then value.to_f
      when String
        begin
          Float(value.strip)
        rescue StandardError
          nil
        end
      end

    return nil if number.nil?
    return nil unless number.finite?
    return 0.0 if number.negative?

    number
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0)
    if small_spots.is_a?(Hash)
      options      = small_spots
      small_spots  = options[:small_spots] || options[:small] || 0
      medium_spots = options[:medium_spots] || options[:medium] || 0
      large_spots  = options[:large_spots] || options[:large] || 0
    end

    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(license_plate_no, car_size)
    plate  = normalize_plate(license_plate_no)
    size   = normalize_size(car_size)
    result = @garage.admit_car(plate, size)

    if result.to_s.include?('is parked at')
      ticket = ParkingTicket.new(plate, size)
      @active_tickets[plate] = ticket
      { success: true, message: result, ticket: ticket }
    else
      { success: false, message: result, ticket: nil }
    end
  end

  def exit_car(license_plate_no)
    plate  = normalize_plate(license_plate_no)
    ticket = plate ? @active_tickets[plate] : nil

    unless ticket
      return {
        success: false,
        message: plate ? "car with license plate no. #{plate} not found" : 'No car found',
        fee: 0.0,
        duration_hours: 0.0
      }
    end

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f
    result   = @garage.exit_car(plate)
    @active_tickets.delete(plate)

    {
      success: result.to_s.include?('exited'),
      message: result,
      fee: fee,
      duration_hours: duration.to_f
    }
  end

  def garage_status
    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   @garage.total_occupied,
      total_available:  @garage.total_available,
      active_tickets:   @active_tickets.size
    }
  end

  def find_ticket(license_plate_no)
    plate = normalize_plate(license_plate_no)
    plate ? @active_tickets[plate] : nil
  end

  def calculate_fee(car_size, duration_hours)
    @fee_calculator.calculate_fee(car_size, duration_hours).to_f
  end

  def ticket_count
    @active_tickets.size
  end

  private

  def normalize_plate(plate)
    return nil if plate.nil?

    string = plate.to_s.strip
    string.empty? ? nil : string
  end

  def normalize_size(size)
    return nil if size.nil?

    string = size.to_s.strip.downcase
    ParkingGarage::VALID_SIZES.include?(string) ? string : nil
  end
end