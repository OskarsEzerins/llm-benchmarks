require 'securerandom'

module ParkingSystemUtils
  VALID_SIZES = %w[small medium large].freeze

  module_function

  def normalize_plate(license_plate)
    return nil if license_plate.nil?

    text = license_plate.to_s.strip
    text.empty? ? nil : text
  rescue StandardError
    nil
  end

  def normalize_size(size)
    return nil if size.nil?

    text = size.to_s.strip.downcase
    VALID_SIZES.include?(text) ? text : nil
  rescue StandardError
    nil
  end

  def normalize_size_string(size)
    normalize_size(size) || size.to_s.strip.downcase
  rescue StandardError
    ''
  end

  def normalize_count(count)
    value = count.to_i
    value.positive? ? value : 0
  rescue StandardError
    0
  end

  def normalize_duration(duration)
    return nil if duration.nil?

    value = Float(duration)
    return nil if value.nan? || value.infinite?

    value
  rescue ArgumentError, TypeError
    nil
  end

  def normalize_time(time)
    return Time.now if time.nil?
    return time if time.is_a?(Time)
    return Time.at(time) if time.is_a?(Numeric)
    return time.to_time if time.respond_to?(:to_time)

    Time.now
  rescue StandardError
    Time.now
  end

  def fetch_option(options, *keys)
    keys.each do |key|
      return options[key] if options.key?(key)
    end
    0
  end
end

class ParkingGarage
  include ParkingSystemUtils

  SPOT_ORDER = {
    'small' => [:small, :medium, :large],
    'medium' => [:medium, :large],
    'large' => [:large]
  }.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small = 0, medium = 0, large = 0)
    if small.is_a?(Hash)
      options = small
      small = fetch_option(options, :small_spots, :small, 'small_spots', 'small')
      medium = fetch_option(options, :medium_spots, :medium, 'medium_spots', 'medium')
      large = fetch_option(options, :large_spots, :large, 'large_spots', 'large')
    end

    @small = normalize_count(small)
    @medium = normalize_count(medium)
    @large = normalize_count(large)
    @parking_spots = { small: [], medium: [], large: [] }
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    size = normalize_size(car_size)
    return 'Invalid car size' unless size

    car = { plate: plate, size: size }

    case size
    when 'small'
      park_in_preferred_order(car, SPOT_ORDER['small']) || 'No space available'
    when 'medium'
      park_in_preferred_order(car, SPOT_ORDER['medium']) || shuffle_medium(car) || 'No space available'
    when 'large'
      park_large(car) || 'No space available'
    end
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    [:small, :medium, :large].each do |spot_type|
      index = @parking_spots[spot_type].index { |car| car[:plate] == plate }
      next unless index

      @parking_spots[spot_type].delete_at(index)
      increment_available(spot_type)
      break
    end

    exit_status(plate)
  end

  def parking_status(car = nil, space = nil)
    return 'No space available' unless car.is_a?(Hash) && space

    plate = car[:plate] || car[:license_plate_no] || car[:license_plate]
    "car with license plate no. #{plate} is parked at #{space}"
  end

  def exit_status(plate = nil)
    normalized = normalize_plate(plate)
    return 'Invalid license plate' unless normalized

    "car with license plate no. #{normalized} exited"
  end

  def plate_present?(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return false unless plate

    @parking_spots.values.any? { |cars| cars.any? { |car| car[:plate] == plate } }
  end

  def shuffle_medium(car)
    return nil unless car.is_a?(Hash)
    return nil unless @small.positive?

    [:medium, :large].each do |spot_type|
      index = @parking_spots[spot_type].index { |occupant| occupant[:size] == 'small' }
      next unless index

      victim = @parking_spots[spot_type].delete_at(index)
      increment_available(spot_type)

      @parking_spots[:small] << victim
      decrement_available(:small)

      @parking_spots[spot_type] << car
      decrement_available(spot_type)

      return parking_status(car, spot_type.to_s)
    end

    nil
  end

  def shuffle_large(car)
    return nil unless car.is_a?(Hash)

    candidate = @parking_spots[:large].each_with_index.find do |occupant, _index|
      destination_for(occupant)
    end
    return nil unless candidate

    victim, index = candidate
    destination = destination_for(victim)
    return nil unless destination

    @parking_spots[:large].delete_at(index)
    increment_available(:large)

    @parking_spots[destination] << victim
    decrement_available(destination)

    @parking_spots[:large] << car
    decrement_available(:large)

    parking_status(car, 'large')
  end

  private

  def park_in_preferred_order(car, order)
    order.each do |spot_type|
      next unless available?(spot_type)

      occupy_spot(spot_type, car)
      return parking_status(car, spot_type.to_s)
    end
    nil
  end

  def park_large(car)
    return parking_status(car, 'large') if available?(:large)

    shuffle_large(car)
  end

  def available?(spot_type)
    case spot_type
    when :small then @small.positive?
    when :medium then @medium.positive?
    when :large then @large.positive?
    else false
    end
  end

  def occupy_spot(spot_type, car)
    @parking_spots[spot_type] << car
    decrement_available(spot_type)
  end

  def increment_available(spot_type)
    case spot_type
    when :small then @small += 1
    when :medium then @medium += 1
    when :large then @large += 1
    end
  end

  def decrement_available(spot_type)
    case spot_type
    when :small then @small -= 1
    when :medium then @medium -= 1
    when :large then @large -= 1
    end
  end

  def destination_for(car)
    return nil unless car.is_a?(Hash)

    case car[:size]
    when 'small'
      return :small if @small.positive?
      return :medium if @medium.positive?
    when 'medium'
      return :medium if @medium.positive?
    end

    nil
  end
end

class ParkingTicket
  include ParkingSystemUtils

  attr_reader :id, :entry_time, :car_size, :license_plate
  alias_method :license_plate_no, :license_plate
  alias_method :ticket_id, :id

  def initialize(license_plate, car_size, entry_time = Time.now)
    @license_plate = normalize_plate(license_plate) || ''
    @car_size = normalize_size_string(car_size)
    @entry_time = normalize_time(entry_time)
    @id = generate_ticket_id
  end

  def duration_hours
    elapsed = (Time.now - @entry_time) / 3600.0
    elapsed.negative? ? 0.0 : elapsed
  rescue StandardError
    0.0
  end

  def valid?
    duration_hours < 24.0
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.uuid}"
  end
end

class ParkingFeeCalculator
  include ParkingSystemUtils

  GRACE_PERIOD_HOURS = 0.25
  EPSILON_HOURS = 1e-6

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
    size = normalize_size(car_size)
    duration = normalize_duration(duration_hours)
    return 0.0 unless size && duration && duration >= 0
    return 0.0 if duration <= GRACE_PERIOD_HOURS + EPSILON_HOURS

    billable_hours = (duration - EPSILON_HOURS).ceil
    billable_hours = 1 if billable_hours < 1

    total = billable_hours * RATES[size]
    [total, MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  include ParkingSystemUtils

  attr_reader :garage, :fee_calculator, :active_tickets
  alias_method :tickets, :active_tickets

  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0)
    if small_spots.is_a?(Hash)
      options = small_spots
      small_spots = fetch_option(options, :small_spots, :small, 'small_spots', 'small')
      medium_spots = fetch_option(options, :medium_spots, :medium, 'medium_spots', 'medium')
      large_spots = fetch_option(options, :large_spots, :large, 'large_spots', 'large')
    end

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    normalized_plate = normalize_plate(plate)
    return failure('Invalid license plate') unless normalized_plate

    normalized_size = normalize_size(size)
    return failure('Invalid car size') unless normalized_size

    message = @garage.admit_car(normalized_plate, normalized_size)

    if message.start_with?('car with license plate no.') && message.include?(' is parked at ')
      ticket = ParkingTicket.new(normalized_plate, normalized_size)
      @active_tickets[normalized_plate] = ticket
      { success: true, message: message, ticket: ticket }
    else
      { success: false, message: message }
    end
  end

  def exit_car(plate)
    normalized_plate = normalize_plate(plate)
    return failure('Invalid license plate') unless normalized_plate

    ticket = @active_tickets[normalized_plate]
    return failure('No active ticket found') unless ticket

    unless @garage.plate_present?(normalized_plate)
      @active_tickets.delete(normalized_plate)
      return failure('Car not found in garage')
    end

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(normalized_plate)

    @active_tickets.delete(normalized_plate)

    { success: true, message: message, fee: fee, duration_hours: duration }
  end

  def garage_status
    total_occupied = @garage.parking_spots.values.inject(0) { |sum, cars| sum + cars.length }

    {
      small_available: @garage.small,
      medium_available: @garage.medium,
      large_available: @garage.large,
      total_occupied: total_occupied,
      total_available: @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(plate)
    normalized_plate = normalize_plate(plate)
    return nil unless normalized_plate

    @active_tickets[normalized_plate]
  end

  private

  def failure(message)
    { success: false, message: message }
  end
end