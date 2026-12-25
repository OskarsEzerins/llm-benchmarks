require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots

  SPOT_KEYS = {
    'small'  => :small_spot,
    'medium' => :medium_spot,
    'large'  => :large_spot
  }.freeze

  COMPATIBLE_SPOTS = {
    'small'  => %w[small medium large].freeze,
    'medium' => %w[medium large].freeze,
    'large'  => %w[large].freeze
  }.freeze

  def initialize(small, medium, large)
    @capacities = {
      'small'  => [small.to_i, 0].max,
      'medium' => [medium.to_i, 0].max,
      'large'  => [large.to_i, 0].max
    }.freeze

    @parking_spots = {
      small_spot:  [],
      medium_spot: [],
      large_spot:  []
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

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s.strip
    size = car_size.to_s.strip.downcase

    return 'Invalid license plate' if plate.empty?
    return 'Invalid car size' unless COMPATIBLE_SPOTS.key?(size)
    return 'Car already parked' if parked?(plate)

    car = { plate: plate, size: size }

    spot = COMPATIBLE_SPOTS.fetch(size).find do |spot_type|
      available_spots(spot_type).positive?
    end

    return park_car(car, spot) if spot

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
    plate = license_plate_no.to_s.strip

    return 'Invalid license plate' if plate.empty?

    @parking_spots.each_value do |cars|
      index = cars.index { |car| car[:plate] == plate }
      next if index.nil?

      cars.delete_at(index)
      return exit_status(plate)
    end

    exit_status
  end

  def parked?(license_plate_no)
    plate = license_plate_no.to_s.strip

    @parking_spots.each_value.any? do |cars|
      cars.any? { |car| car[:plate] == plate }
    end
  end

  def shuffle_medium(car)
    return park_car(car, 'medium') if make_room('medium')
    return park_car(car, 'large') if make_room('large')

    parking_status
  end

  def shuffle_large(car)
    return park_car(car, 'large') if make_room('large')

    parking_status
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      'No space available'
    end
  end

  def exit_status(plate = nil)
    if plate
      "car with license plate no. #{plate} exited"
    else
      'Car not found'
    end
  end

  private

  def cars_in(spot_type)
    @parking_spots.fetch(SPOT_KEYS.fetch(spot_type))
  end

  def available_spots(spot_type)
    @capacities.fetch(spot_type) - cars_in(spot_type).length
  end

  def park_car(car, spot_type)
    return parking_status unless available_spots(spot_type).positive?
    return parking_status unless COMPATIBLE_SPOTS.fetch(car[:size], []).include?(spot_type)

    cars_in(spot_type) << car
    parking_status(car, spot_type)
  end

  def make_room(spot_type)
    return true if available_spots(spot_type).positive?

    SPOT_KEYS.each_key do |smaller_spot|
      break if smaller_spot == spot_type

      candidate = cars_in(spot_type).find do |car|
        COMPATIBLE_SPOTS.fetch(car[:size]).include?(smaller_spot)
      end

      next unless candidate
      next unless make_room(smaller_spot)

      cars_in(spot_type).delete(candidate)
      cars_in(smaller_spot) << candidate

      return true
    end

    false
  end
end

class ParkingTicket
  attr_reader :id, :license_plate, :entry_time, :car_size

  alias ticket_id id
  alias license_plate_no license_plate

  VALIDITY_HOURS = 24.0

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size = car_size.to_s.strip.downcase
    @entry_time = entry_time
  end

  def duration_hours
    return 0.0 unless @entry_time.is_a?(Time)

    [(Time.now - @entry_time) / 3600.0, 0.0].max
  end

  def valid?
    return false unless @entry_time.is_a?(Time)
    return false if @license_plate.empty?
    return false unless ParkingGarage::COMPATIBLE_SPOTS.key?(@car_size)

    elapsed = Time.now - @entry_time
    elapsed >= 0 && elapsed < VALIDITY_HOURS * 3600
  end

  private

  def generate_ticket_id
    SecureRandom.uuid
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
  HOURS_PER_DAY = 24.0

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.strip.downcase

    return 0.0 unless RATES.key?(size)
    return 0.0 unless duration_hours.is_a?(Numeric)
    return 0.0 unless duration_hours.real? && duration_hours.finite?

    duration = duration_hours.to_f

    return 0.0 unless duration.finite?
    return 0.0 if duration <= GRACE_PERIOD

    rate = RATES.fetch(size)
    daily_maximum = MAX_FEE.fetch(size)

    full_days, remaining_hours = duration.divmod(HOURS_PER_DAY)

    total = full_days * daily_maximum

    remaining_hours -= GRACE_PERIOD if full_days.zero?

    billable_hours = [remaining_hours, 0.0].max.ceil
    partial_day_fee = [billable_hours * rate, daily_maximum].min

    (total + partial_day_fee).to_f
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots, medium_spots, large_spots)
    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    license_plate = plate.to_s.strip
    car_size = size.to_s.strip.downcase

    if license_plate.empty?
      return { success: false, message: 'Invalid license plate' }
    end

    unless ParkingGarage::COMPATIBLE_SPOTS.key?(car_size)
      return { success: false, message: 'Invalid car size' }
    end

    if @active_tickets.key?(license_plate)
      return { success: false, message: 'Car already parked' }
    end

    message = @garage.admit_car(license_plate, car_size)

    unless message.start_with?("car with license plate no. #{license_plate} is parked at ")
      return { success: false, message: message }
    end

    ticket = ParkingTicket.new(license_plate, car_size)
    @active_tickets[license_plate] = ticket

    {
      success: true,
      message: message,
      ticket: ticket
    }
  end

  def exit_car(plate)
    license_plate = plate.to_s.strip

    if license_plate.empty?
      return { success: false, message: 'Invalid license plate' }
    end

    ticket = @active_tickets[license_plate]

    unless ticket
      return { success: false, message: 'No active ticket found' }
    end

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(license_plate)

    unless message == @garage.exit_status(license_plate)
      return { success: false, message: message }
    end

    @active_tickets.delete(license_plate)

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

    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: @garage.parking_spots.values.sum(&:length),
      total_available: small_available + medium_available + large_available
    }
  end

  def find_ticket(plate)
    @active_tickets[plate.to_s.strip]
  end
end