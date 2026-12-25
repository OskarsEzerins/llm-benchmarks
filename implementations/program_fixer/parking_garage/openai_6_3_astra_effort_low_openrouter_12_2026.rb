require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  VALID_SIZES = %w[small medium large].freeze

  def initialize(small, medium, large)
    @small = [small.to_s.to_i, 0].max
    @medium = [medium.to_s.to_i, 0].max
    @large = [large.to_s.to_i, 0].max

    @parking_spots = {
      small_spot: [],
      medium_spot: [],
      large_spot: []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s.strip
    size = car_size.to_s.strip.downcase

    return 'Invalid license plate' if plate.empty?
    return 'Invalid car size' unless VALID_SIZES.include?(size)
    return 'Car already parked' if parked?(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small.positive?
        park_car(car, 'small')
      elsif @medium.positive?
        park_car(car, 'medium')
      elsif @large.positive?
        park_car(car, 'large')
      else
        parking_status
      end
    when 'medium'
      if @medium.positive?
        park_car(car, 'medium')
      elsif @large.positive?
        park_car(car, 'large')
      else
        shuffle_medium(car)
      end
    when 'large'
      if @large.positive?
        park_car(car, 'large')
      else
        shuffle_large(car)
      end
    end
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s.strip

    return 'Invalid license plate' if plate.empty?

    @parking_spots.each do |spot, cars|
      index = cars.index { |car| car[:plate] == plate }
      next if index.nil?

      cars.delete_at(index)

      case spot
      when :small_spot
        @small += 1
      when :medium_spot
        @medium += 1
      when :large_spot
        @large += 1
      end

      return exit_status(plate)
    end

    exit_status
  end

  def shuffle_medium(car)
    return parking_status unless @small.positive?

    small_car = @parking_spots[:medium_spot].find do |parked_car|
      parked_car[:size] == 'small'
    end

    if small_car
      move_car(small_car, 'medium', 'small')
      return park_car(car, 'medium')
    end

    small_car = @parking_spots[:large_spot].find do |parked_car|
      parked_car[:size] == 'small'
    end

    if small_car
      move_car(small_car, 'large', 'small')
      return park_car(car, 'large')
    end

    parking_status
  end

  def shuffle_large(car)
    small_car = @parking_spots[:large_spot].find do |parked_car|
      parked_car[:size] == 'small'
    end

    medium_car = @parking_spots[:large_spot].find do |parked_car|
      parked_car[:size] == 'medium'
    end

    if small_car && @small.positive?
      move_car(small_car, 'large', 'small')
      return park_car(car, 'large')
    end

    if medium_car && @medium.positive?
      move_car(medium_car, 'large', 'medium')
      return park_car(car, 'large')
    end

    if small_car && @medium.positive?
      move_car(small_car, 'large', 'medium')
      return park_car(car, 'large')
    end

    if medium_car && @small.positive?
      small_in_medium = @parking_spots[:medium_spot].find do |parked_car|
        parked_car[:size] == 'small'
      end

      if small_in_medium
        move_car(small_in_medium, 'medium', 'small')
        move_car(medium_car, 'large', 'medium')
        return park_car(car, 'large')
      end
    end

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

  def parked?(plate)
    @parking_spots.values.any? do |cars|
      cars.any? { |car| car[:plate] == plate }
    end
  end

  def park_car(car, space)
    @parking_spots[:"#{space}_spot"] << car
    adjust_availability(space, -1)
    parking_status(car, space)
  end

  def move_car(car, from, to)
    @parking_spots[:"#{from}_spot"].delete(car)
    @parking_spots[:"#{to}_spot"] << car

    adjust_availability(from, 1)
    adjust_availability(to, -1)
  end

  def adjust_availability(space, amount)
    case space
    when 'small'
      @small += amount
    when 'medium'
      @medium += amount
    when 'large'
      @large += amount
    end
  end
end

class ParkingTicket
  attr_reader :id, :license_plate, :car_size, :entry_time

  alias ticket_id id
  alias license_plate_no license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size = car_size.to_s.strip.downcase
    @entry_time = entry_time.is_a?(Time) ? entry_time : Time.now
  end

  def duration_hours
    (Time.now - @entry_time) / 3600.0
  end

  def valid?
    duration = duration_hours
    duration >= 0.0 && duration < 24.0
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.uuid}"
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

  GRACE_PERIOD = 0.25
  HOURS_PER_DAY = 24.0

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.strip.downcase

    return 0.0 unless RATES.key?(size)
    return 0.0 unless duration_hours.is_a?(Numeric)
    return 0.0 if duration_hours.is_a?(Complex)

    duration = duration_hours.to_f

    return 0.0 unless duration.finite?
    return 0.0 if duration <= GRACE_PERIOD

    full_days, remaining_hours = duration.divmod(HOURS_PER_DAY)

    daily_maximum = MAX_FEE.fetch(size)
    hourly_rate = RATES.fetch(size)

    full_days_fee = full_days * daily_maximum
    remaining_fee = [remaining_hours.ceil * hourly_rate, daily_maximum].min

    (full_days_fee + remaining_fee).to_f
  rescue ArgumentError, TypeError, RangeError
    0.0
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots, medium_spots, large_spots)
    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(license_plate, car_size)
    plate = license_plate.to_s.strip
    size = car_size.to_s.strip.downcase

    if plate.empty?
      return { success: false, message: 'Invalid license plate' }
    end

    unless ParkingGarage::VALID_SIZES.include?(size)
      return { success: false, message: 'Invalid car size' }
    end

    if @active_tickets.key?(plate)
      return { success: false, message: 'Car already parked' }
    end

    message = @garage.admit_car(plate, size)

    unless message.start_with?("car with license plate no. #{plate} is parked at ")
      return { success: false, message: message }
    end

    ticket = ParkingTicket.new(plate, size)
    @active_tickets[plate] = ticket

    {
      success: true,
      message: message,
      ticket: ticket
    }
  end

  def exit_car(license_plate)
    plate = license_plate.to_s.strip

    if plate.empty?
      return { success: false, message: 'Invalid license plate' }
    end

    ticket = @active_tickets[plate]

    unless ticket
      return { success: false, message: 'No active ticket found' }
    end

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(plate)

    unless message == @garage.exit_status(plate)
      return { success: false, message: message }
    end

    @active_tickets.delete(plate)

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
      total_occupied: @garage.parking_spots.values.sum(&:length),
      total_available: @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(license_plate)
    @active_tickets[license_plate.to_s.strip]
  end
end