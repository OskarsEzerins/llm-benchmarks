require 'securerandom'

class ParkingGarage
  SIZES = %w[small medium large].freeze

  attr_reader :parking_spots

  def initialize(small, medium, large)
    @capacity = {
      'small'  => [small.to_i, 0].max,
      'medium' => [medium.to_i, 0].max,
      'large'  => [large.to_i, 0].max
    }

    @parking_spots = {
      small_spot:  [],
      medium_spot: [],
      large_spot:  []
    }
  end

  def small
    available('small')
  end

  def medium
    available('medium')
  end

  def large
    available('large')
  end

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s.strip
    size  = car_size.to_s.strip.downcase
    return parking_status if plate.empty? || !SIZES.include?(size)
    return "car with license plate no. #{plate} is already parked" if parked?(plate)

    car = { plate: plate, size: size }
    spot = SIZES.drop(SIZES.index(size)).find { |type| available(type).positive? }
    return park(car, spot) if spot

    case size
    when 'medium' then shuffle_medium(car)
    when 'large'  then shuffle_large(car)
    else parking_status
    end
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s.strip

    @parking_spots.each_value do |cars|
      car = cars.find { |c| c[:plate] == plate }
      next unless car

      cars.delete(car)
      return exit_status(plate)
    end

    exit_status
  end

  def shuffle_medium(car)
    %w[medium large].each do |type|
      victim = spots(type).find { |c| c[:size] == 'small' }
      next unless victim && small.positive?

      move(victim, type, 'small')
      return park(car, type)
    end

    parking_status
  end

  def shuffle_large(car)
    spots('large').each do |victim|
      destination = destination_for(victim)
      next unless destination

      move(victim, 'large', destination)
      return park(car, 'large')
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    return 'No space available' unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    plate ? "car with license plate no. #{plate} exited" : 'Car not found'
  end

  private

  def spots(type)
    @parking_spots[:"#{type}_spot"]
  end

  def available(type)
    @capacity[type] - spots(type).size
  end

  def parked?(plate)
    @parking_spots.values.any? { |cars| cars.any? { |c| c[:plate] == plate } }
  end

  def park(car, type)
    spots(type) << car
    parking_status(car, type)
  end

  def move(car, from, to)
    spots(from).delete(car)
    spots(to) << car
  end

  # Finds where a car in a large spot can go, freeing a medium spot if needed.
  def destination_for(car)
    case car[:size]
    when 'small'
      %w[small medium].find { |type| available(type).positive? }
    when 'medium'
      return 'medium' if medium.positive?

      blocker = spots('medium').find { |c| c[:size] == 'small' }
      return unless blocker && small.positive?

      move(blocker, 'medium', 'small')
      'medium'
    end
  end
end

class ParkingTicket
  MAX_VALID_HOURS = 24.0

  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time
  end

  alias license license_plate
  alias license_plate_no license_plate

  def duration_hours
    (Time.now - entry_time) / 3600.0
  end

  def valid?
    duration_hours <= MAX_VALID_HOURS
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

  GRACE_PERIOD_HOURS = 0.25

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)
    return 0.0 unless duration_hours.is_a?(Numeric) && duration_hours.real?
    return 0.0 unless duration_hours.to_f.finite?

    # Rounding avoids charging an extra hour for sub-second timing drift
    hours = duration_hours.to_f.round(4)
    return 0.0 if hours <= GRACE_PERIOD_HOURS

    [hours.ceil * RATES[size], MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(license_plate_no, car_size)
    plate   = license_plate_no.to_s.strip
    message = @garage.admit_car(plate, car_size)

    return { success: false, message: message } unless message.include?(' is parked at ')

    ticket = ParkingTicket.new(plate, car_size)
    @active_tickets[plate] = ticket
    { success: true, message: message, ticket: ticket }
  end

  def exit_car(license_plate_no)
    plate  = license_plate_no.to_s.strip
    ticket = @active_tickets[plate]
    return { success: false, message: 'Car not found', fee: 0.0, duration_hours: 0.0 } unless ticket

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message  = @garage.exit_car(plate)
    @active_tickets.delete(plate)

    { success: true, message: message, fee: fee, duration_hours: duration }
  end

  def garage_status
    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   @active_tickets.size,
      total_available:  @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(license_plate_no)
    @active_tickets[license_plate_no.to_s.strip]
  end
end