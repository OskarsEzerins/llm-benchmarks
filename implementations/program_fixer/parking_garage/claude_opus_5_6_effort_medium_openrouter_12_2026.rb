require 'securerandom'

class ParkingGarage
  VALID_SIZES = %w[small medium large].freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small  = [small.to_i, 0].max
    @medium = [medium.to_i, 0].max
    @large  = [large.to_i, 0].max

    @parking_spots = {
      small_spot:  [],
      medium_spot: [],
      large_spot:  []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s
    size  = car_size.to_s.strip.downcase

    return parking_status if plate.strip.empty? || !VALID_SIZES.include?(size)
    return "car with license plate no. #{plate} is already parked" if parked?(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small > 0
        park(car, 'small')
      elsif @medium > 0
        park(car, 'medium')
      elsif @large > 0
        park(car, 'large')
      else
        parking_status
      end
    when 'medium'
      if @medium > 0
        park(car, 'medium')
      elsif @large > 0
        park(car, 'large')
      else
        shuffle_medium(car)
      end
    when 'large'
      if @large > 0
        park(car, 'large')
      else
        shuffle_large(car)
      end
    end
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s

    VALID_SIZES.each do |space|
      car = spots_for(space).find { |c| c[:plate] == plate }
      next unless car

      remove_car(car, space)
      return exit_status(plate)
    end

    exit_status
  end

  private

  # Frees a medium or large spot by moving a small car into a small spot.
  def shuffle_medium(car)
    return parking_status unless @small > 0

    %w[medium large].each do |space|
      small_car = find_by_size(space, 'small')
      next unless small_car

      move_car(small_car, space, 'small')
      return park(car, space)
    end

    parking_status
  end

  # Frees a large spot by moving a smaller car into a spot that fits it.
  def shuffle_large(car)
    small_car = find_by_size('large', 'small')
    if small_car && (@small > 0 || @medium > 0)
      move_car(small_car, 'large', @small > 0 ? 'small' : 'medium')
      return park(car, 'large')
    end

    medium_car = find_by_size('large', 'medium')
    if medium_car && free_medium_spot
      move_car(medium_car, 'large', 'medium')
      return park(car, 'large')
    end

    parking_status
  end

  # Ensures a medium spot is open, relocating a small car if necessary.
  def free_medium_spot
    return true if @medium > 0
    return false unless @small > 0

    small_car = find_by_size('medium', 'small')
    return false unless small_car

    move_car(small_car, 'medium', 'small')
    true
  end

  def park(car, space)
    place_car(car, space)
    parking_status(car, space)
  end

  def move_car(car, from, to)
    remove_car(car, from)
    place_car(car, to)
  end

  def place_car(car, space)
    spots_for(space) << car
    adjust_available(space, -1)
  end

  def remove_car(car, space)
    spots_for(space).delete(car)
    adjust_available(space, 1)
  end

  def adjust_available(space, delta)
    case space
    when 'small'  then @small += delta
    when 'medium' then @medium += delta
    when 'large'  then @large += delta
    end
  end

  def spots_for(space)
    @parking_spots[:"#{space}_spot"]
  end

  def find_by_size(space, size)
    spots_for(space).find { |c| c[:size] == size }
  end

  def parked?(plate)
    @parking_spots.values.any? { |cars| cars.any? { |c| c[:plate] == plate } }
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      'No space available'
    end
  end

  def exit_status(plate = nil)
    plate ? "car with license plate no. #{plate} exited" : 'Car not found'
  end
end

class ParkingTicket
  SECONDS_PER_HOUR = 3600.0
  MAX_VALID_HOURS  = 24.0

  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time
  end

  def duration_hours
    [(Time.now - @entry_time) / SECONDS_PER_HOUR, 0.0].max
  end

  def valid?
    duration_hours <= MAX_VALID_HOURS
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
    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)
    return 0.0 unless duration_hours.is_a?(Numeric) && duration_hours.real?

    duration = duration_hours.to_f
    return 0.0 unless duration.finite?

    # Drop sub-second noise so an exact 2-hour stay is not billed as 3 hours.
    duration = duration.round(4)
    return 0.0 if duration <= GRACE_PERIOD_HOURS

    [duration.ceil * RATES[size], MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    plate_key = plate.to_s
    message   = @garage.admit_car(plate_key, size)

    if message.match?(/is parked at (small|medium|large)\z/)
      ticket = ParkingTicket.new(plate_key, size)
      @active_tickets[plate_key] = ticket
      { success: true, message: message, ticket: ticket }
    else
      { success: false, message: message }
    end
  end

  def exit_car(plate)
    plate_key = plate.to_s
    ticket    = @active_tickets[plate_key]
    return { success: false, message: 'Car not found: no active ticket' } unless ticket

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message  = @garage.exit_car(plate_key)
    @active_tickets.delete(plate_key)

    { success: true, message: message, fee: fee, duration_hours: duration.round(2) }
  end

  def garage_status
    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   @garage.parking_spots.values.sum(&:size),
      total_available:  @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(plate)
    @active_tickets[plate.to_s]
  end
end