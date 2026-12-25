require 'securerandom'

class ParkingGarage
  SIZES = %w[small medium large].freeze
  SPOT_KEYS = {
    'small'  => :small_spot,
    'medium' => :medium_spot,
    'large'  => :large_spot
  }.freeze
  NO_SPACE = 'No space available'.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small = 0, medium = 0, large = 0)
    @small  = normalize_count(small)
    @medium = normalize_count(medium)
    @large  = normalize_count(large)

    @parking_spots = {
      small_spot:  [],
      medium_spot: [],
      large_spot:  []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    size  = normalize_size(car_size)

    return NO_SPACE unless plate && size
    return NO_SPACE if find_car(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      spot = %w[small medium large].find { |s| available(s).positive? }
      return NO_SPACE unless spot
      park(car, spot)
    when 'medium'
      spot = %w[medium large].find { |s| available(s).positive? }
      return park(car, spot) if spot
      shuffle_medium(car)
    when 'large'
      return park(car, 'large') if available('large').positive?
      shuffle_large(car)
    else
      NO_SPACE
    end
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return 'Car not found' unless plate

    SPOT_KEYS.each do |size, key|
      car = @parking_spots[key].find { |c| c[:plate] == plate }
      next unless car

      @parking_spots[key].delete(car)
      adjust(size, 1)
      return "car with license plate no. #{plate} exited"
    end

    "car with license plate no. #{plate} not found"
  end

  def find_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return nil unless plate

    @parking_spots.each_value do |cars|
      found = cars.find { |c| c[:plate] == plate }
      return found if found
    end
    nil
  end

  def parked?(license_plate_no)
    !find_car(license_plate_no).nil?
  end

  def total_occupied
    @parking_spots.values.inject(0) { |sum, cars| sum + cars.size }
  end

  def total_available
    @small + @medium + @large
  end

  def available_spots
    { small: @small, medium: @medium, large: @large }
  end

  private

  def park(car, spot)
    @parking_spots[SPOT_KEYS[spot]] << car
    adjust(spot, -1)
    "car with license plate no. #{car[:plate]} is parked at #{spot}"
  end

  def move_car(car, from, to)
    @parking_spots[SPOT_KEYS[from]].delete(car)
    adjust(from, 1)
    @parking_spots[SPOT_KEYS[to]] << car
    adjust(to, -1)
  end

  def shuffle_medium(car)
    return NO_SPACE unless @small.positive?

    %w[medium large].each do |source|
      victim = @parking_spots[SPOT_KEYS[source]].find { |c| c[:size] == 'small' }
      next unless victim

      move_car(victim, source, 'small')
      return park(car, source)
    end

    NO_SPACE
  end

  def shuffle_large(car)
    victims = @parking_spots[:large_spot].select { |c| c[:size] != 'large' }

    victims.each do |victim|
      target =
        if victim[:size] == 'medium'
          @medium.positive? ? 'medium' : nil
        elsif @medium.positive?
          'medium'
        elsif @small.positive?
          'small'
        end

      next unless target

      move_car(victim, 'large', target)
      return park(car, 'large')
    end

    NO_SPACE
  end

  def available(size)
    case size
    when 'small'  then @small
    when 'medium' then @medium
    when 'large'  then @large
    else 0
    end
  end

  def adjust(size, delta)
    case size
    when 'small'  then @small  = [@small + delta, 0].max
    when 'medium' then @medium = [@medium + delta, 0].max
    when 'large'  then @large  = [@large + delta, 0].max
    end
  end

  def normalize_plate(license_plate_no)
    return nil if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    plate.empty? ? nil : plate
  end

  def normalize_size(car_size)
    return nil if car_size.nil?

    size = car_size.to_s.strip.downcase
    SIZES.include?(size) ? size : nil
  end

  def normalize_count(value)
    count = begin
      Integer(value.to_s.strip, 10)
    rescue StandardError
      0
    end
    count.negative? ? 0 : count
  end
end

class ParkingTicket
  VALID_SIZES = %w[small medium large].freeze
  MAX_HOURS = 24

  attr_reader :id, :license_plate, :car_size, :entry_time
  alias_method :license_plate_no, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.nil? ? '' : license_plate.to_s.strip
    @car_size      = car_size.nil? ? '' : car_size.to_s.strip.downcase
    @entry_time    = entry_time.is_a?(Time) ? entry_time : Time.now
  end

  def duration_hours(now = Time.now)
    reference = now.is_a?(Time) ? now : Time.now
    hours = (reference - @entry_time) / 3600.0
    hours.negative? ? 0.0 : hours.to_f
  end

  def valid?
    duration_hours < MAX_HOURS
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

  def calculate_fee(car_size, duration_hours)
    size  = normalize_size(car_size)
    hours = normalize_duration(duration_hours)

    return 0.0 unless size
    return 0.0 if hours.nil? || hours <= GRACE_PERIOD

    billed_hours = hours.ceil
    total = billed_hours * RATES[size]
    [total, MAX_FEE[size]].min.to_f
  end

  def hourly_rate(car_size)
    size = normalize_size(car_size)
    size ? RATES[size] : 0.0
  end

  def daily_maximum(car_size)
    size = normalize_size(car_size)
    size ? MAX_FEE[size] : 0.0
  end

  private

  def normalize_size(car_size)
    return nil if car_size.nil?

    size = car_size.to_s.strip.downcase
    RATES.key?(size) ? size : nil
  end

  def normalize_duration(duration_hours)
    value = begin
      Float(duration_hours)
    rescue StandardError
      nil
    end
    return nil if value.nil?
    return nil if value.respond_to?(:finite?) && !value.finite?

    value.negative? ? 0.0 : value
  end
end

class ParkingGarageManager
  SIZES = %w[small medium large].freeze

  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_count = nil, medium_count = nil, large_count = nil,
                 small_spots: nil, medium_spots: nil, large_spots: nil,
                 small: nil, medium: nil, large: nil)
    s = small_count || small_spots || small || 0
    m = medium_count || medium_spots || medium || 0
    l = large_count || large_spots || large || 0

    @garage         = ParkingGarage.new(s, m, l)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    size  = normalize_size(car_size)

    return failure('Invalid license plate') unless plate
    return failure('Invalid car size') unless size

    if @active_tickets.key?(plate)
      return failure("car with license plate no. #{plate} is already in the garage")
    end

    message = @garage.admit_car(plate, size)

    if message.is_a?(String) && message.include?('is parked at')
      ticket = ParkingTicket.new(plate, size)
      @active_tickets[plate] = ticket
      { success: true, message: message, ticket: ticket }
    else
      failure(message.is_a?(String) ? message : ParkingGarage::NO_SPACE)
    end
  end

  def exit_car(license_plate_no)
    plate  = normalize_plate(license_plate_no)
    ticket = plate ? @active_tickets[plate] : nil

    unless ticket
      return {
        success: false,
        message: "No active ticket found for license plate no. #{plate}",
        fee: 0.0,
        duration_hours: 0.0
      }
    end

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message  = @garage.exit_car(plate)
    @active_tickets.delete(plate)

    {
      success: true,
      message: message,
      fee: fee.to_f,
      duration_hours: duration.to_f
    }
  end

  def garage_status
    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   @garage.total_occupied,
      total_available:  @garage.total_available
    }
  end

  def find_ticket(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return nil unless plate

    @active_tickets[plate]
  end

  def active_ticket_count
    @active_tickets.size
  end

  def parked?(license_plate_no)
    @garage.parked?(license_plate_no)
  end

  def calculate_fee(license_plate_no)
    ticket = find_ticket(license_plate_no)
    return 0.0 unless ticket

    @fee_calculator.calculate_fee(ticket.car_size, ticket.duration_hours).to_f
  end

  private

  def failure(message)
    { success: false, message: message, ticket: nil }
  end

  def normalize_plate(license_plate_no)
    return nil if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    plate.empty? ? nil : plate
  end

  def normalize_size(car_size)
    return nil if car_size.nil?

    size = car_size.to_s.strip.downcase
    SIZES.include?(size) ? size : nil
  end
end