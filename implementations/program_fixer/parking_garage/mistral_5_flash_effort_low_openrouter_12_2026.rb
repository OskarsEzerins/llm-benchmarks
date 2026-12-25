require 'securerandom'

module ParkingInput
  VALID_SIZES = %w[small medium large].freeze

  module_function

  def license_plate(value)
    return nil if value.nil?

    plate = value.to_s.strip
    plate.empty? ? nil : plate
  end

  def car_size(value)
    return nil if value.nil?

    size = value.to_s.strip.downcase
    VALID_SIZES.include?(size) ? size : nil
  end
end

class ParkingGarage
  SPOT_KEYS = {
    'small' => :small_spot,
    'medium' => :medium_spot,
    'large' => :large_spot
  }.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small = normalize_count(small)
    @medium = normalize_count(medium)
    @large = normalize_count(large)

    @parking_spots = {
      small_spot: [],
      medium_spot: [],
      large_spot: []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingInput.license_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    size = ParkingInput.car_size(car_size)
    return 'Invalid car size' unless size

    return "Car with license plate no. #{plate} is already parked" if find_parked_car(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      return park(car, 'small') if @small.positive?
      return park(car, 'medium') if @medium.positive?
      return park(car, 'large') if @large.positive?

      parking_status
    when 'medium'
      return park(car, 'medium') if @medium.positive?
      return park(car, 'large') if @large.positive?

      shuffle_medium(car)
    when 'large'
      return park(car, 'large') if @large.positive?

      shuffle_large(car)
    end
  end

  def exit_car(license_plate_no)
    plate = ParkingInput.license_plate(license_plate_no)
    return exit_status unless plate

    SPOT_KEYS.each_key do |spot_type|
      spots = @parking_spots[SPOT_KEYS[spot_type]]
      index = spots.index { |car| car[:plate] == plate }

      next unless index

      spots.delete_at(index)
      change_availability(spot_type, 1)
      return exit_status(plate)
    end

    exit_status
  end

  def shuffle_medium(car)
    if @small.positive?
      small_in_medium = @parking_spots[:medium_spot].find do |parked_car|
        parked_car[:size] == 'small'
      end

      if small_in_medium
        relocate(small_in_medium, 'medium', 'small')
        return park(car, 'medium')
      end

      small_in_large = @parking_spots[:large_spot].find do |parked_car|
        parked_car[:size] == 'small'
      end

      if small_in_large
        relocate(small_in_large, 'large', 'small')
        return park(car, 'large')
      end

      medium_in_large = @parking_spots[:large_spot].find do |parked_car|
        parked_car[:size] == 'medium'
      end

      if small_in_medium && medium_in_large
        relocate(small_in_medium, 'medium', 'small')
        relocate(medium_in_large, 'large', 'medium')
        return park(car, 'large')
      end
    end

    parking_status
  end

  def shuffle_large(car)
    medium_in_large = @parking_spots[:large_spot].find do |parked_car|
      parked_car[:size] == 'medium'
    end
    small_in_large = @parking_spots[:large_spot].find do |parked_car|
      parked_car[:size] == 'small'
    end

    if medium_in_large && @medium.positive?
      relocate(medium_in_large, 'large', 'medium')
      return park(car, 'large')
    end

    if small_in_large
      destination = if @small.positive?
                      'small'
                    elsif @medium.positive?
                      'medium'
                    end

      if destination
        relocate(small_in_large, 'large', destination)
        return park(car, 'large')
      end
    end

    if @small.positive? && medium_in_large
      small_in_medium = @parking_spots[:medium_spot].find do |parked_car|
        parked_car[:size] == 'small'
      end

      if small_in_medium
        relocate(small_in_medium, 'medium', 'small')
        relocate(medium_in_large, 'large', 'medium')
        return park(car, 'large')
      end
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    return "No space available" unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    return 'Car not found' unless plate

    "car with license plate no. #{plate} exited"
  end

  def occupied_count
    @parking_spots.values.inject(0) { |total, spots| total + spots.length }
  end

  def available_count
    @small + @medium + @large
  end

  private

  def normalize_count(value)
    count = Integer(value)
    count.negative? ? 0 : count
  rescue ArgumentError, TypeError
    0
  end

  def find_parked_car(plate)
    SPOT_KEYS.each_key do |spot_type|
      car = @parking_spots[SPOT_KEYS[spot_type]].find do |parked_car|
        parked_car[:plate] == plate
      end
      return car if car
    end

    nil
  end

  def park(car, spot_type)
    @parking_spots[SPOT_KEYS[spot_type]] << car
    change_availability(spot_type, -1)
    parking_status(car, spot_type)
  end

  def relocate(car, from_spot, to_spot)
    @parking_spots[SPOT_KEYS[from_spot]].delete(car)
    change_availability(from_spot, 1)
    @parking_spots[SPOT_KEYS[to_spot]] << car
    change_availability(to_spot, -1)
  end

  def change_availability(spot_type, amount)
    variable = "@#{spot_type}"
    instance_variable_set(variable, instance_variable_get(variable) + amount)
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = license_plate.nil? ? '' : license_plate.to_s
    @car_size = car_size.to_s.strip.downcase
    @entry_time = entry_time || Time.now
  end

  def license_plate_no
    @license_plate
  end

  def license
    @license_plate
  end

  def duration_hours
    (Time.now - @entry_time).to_f / 3600.0
  rescue ArgumentError, TypeError
    0.0
  end

  def valid?
    hours = duration_hours
    hours >= 0.0 && hours < 24.0
  rescue ArgumentError, TypeError
    false
  end

  private

  def generate_ticket_id
    SecureRandom.uuid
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
    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)

    duration = Float(duration_hours)
    return 0.0 unless duration.finite? && duration.positive?
    return 0.0 if duration <= GRACE_PERIOD_HOURS

    billable_hours = (duration - GRACE_PERIOD_HOURS).ceil
    total = billable_hours * RATES[size]

    [total, MAX_FEE[size]].min.to_f
  rescue ArgumentError, TypeError
    0.0
  end
end

class ParkingGarageManager
  attr_reader :garage, :active_tickets

  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0, **options)
    if small_spots.is_a?(Hash)
      options = small_spots.merge(options)
      small_spots = 0
    end

    small_spots = options.fetch(:small_spots, small_spots)
    medium_spots = options.fetch(:medium_spots, medium_spots)
    large_spots = options.fetch(:large_spots, large_spots)

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    normalized_plate = ParkingInput.license_plate(plate)
    unless normalized_plate
      return { success: false, message: 'Invalid license plate' }
    end

    normalized_size = ParkingInput.car_size(size)
    return { success: false, message: 'Invalid car size' } unless normalized_size

    message = @garage.admit_car(normalized_plate, normalized_size)

    if message.include?(' is parked at ')
      ticket = ParkingTicket.new(normalized_plate, normalized_size)
      @active_tickets[normalized_plate] = ticket

      {
        success: true,
        message: message,
        ticket: ticket
      }
    else
      { success: false, message: message }
    end
  end

  def exit_car(plate)
    normalized_plate = ParkingInput.license_plate(plate)
    return { success: false, message: 'Invalid license plate' } unless normalized_plate

    ticket = @active_tickets[normalized_plate]
    return { success: false, message: 'No active ticket found' } unless ticket

    duration = ticket.duration_hours.to_f
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f
    message = @garage.exit_car(normalized_plate)

    unless message.include?(' exited')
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
      total_occupied: @garage.occupied_count,
      total_available: @garage.available_count
    }
  end

  def find_ticket(plate)
    normalized_plate = ParkingInput.license_plate(plate)
    return nil unless normalized_plate

    @active_tickets[normalized_plate]
  end
end