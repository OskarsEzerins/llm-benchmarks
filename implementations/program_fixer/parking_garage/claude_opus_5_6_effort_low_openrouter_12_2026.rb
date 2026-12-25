require 'securerandom'

class ParkingGarage
  VALID_SIZES = %w[small medium large].freeze

  # Spot types each car size may use, in order of preference
  SPOT_PREFERENCES = {
    'small'  => %w[small medium large],
    'medium' => %w[medium large],
    'large'  => %w[large]
  }.freeze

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
    plate = license_plate_no.to_s.strip
    size  = car_size.to_s.strip.downcase

    return 'Invalid license plate' if plate.empty?
    return 'Invalid car size' unless VALID_SIZES.include?(size)
    return "car with license plate no. #{plate} is already parked" if parked?(plate)

    car  = { plate: plate, size: size }
    spot = SPOT_PREFERENCES[size].find { |type| available(type).positive? }

    if spot
      park(car, spot)
      parking_status(car, spot)
    elsif size == 'medium'
      shuffle_medium(car)
    elsif size == 'large'
      shuffle_large(car)
    else
      parking_status
    end
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s.strip
    return exit_status if plate.empty?

    VALID_SIZES.each do |spot|
      car = spots_for(spot).find { |c| c[:plate] == plate }
      next unless car

      remove(car, spot)
      return exit_status(plate)
    end

    exit_status
  end

  def total_occupied
    @parking_spots.values.sum(&:size)
  end

  def total_available
    @small + @medium + @large
  end

  private

  def spots_for(type)
    @parking_spots[:"#{type}_spot"]
  end

  def available(type)
    case type
    when 'small'  then @small
    when 'medium' then @medium
    when 'large'  then @large
    else 0
    end
  end

  def adjust_available(type, delta)
    case type
    when 'small'  then @small += delta
    when 'medium' then @medium += delta
    when 'large'  then @large += delta
    end
  end

  def parked?(plate)
    @parking_spots.values.any? { |cars| cars.any? { |c| c[:plate] == plate } }
  end

  def park(car, spot)
    spots_for(spot) << car
    adjust_available(spot, -1)
  end

  def remove(car, spot)
    spots_for(spot).delete(car)
    adjust_available(spot, 1)
  end

  # Moves one car of the given size between spot types, if possible
  def relocate(size, from, to)
    return false unless available(to).positive?

    car = spots_for(from).find { |c| c[:size] == size }
    return false unless car

    remove(car, from)
    park(car, to)
    true
  end

  # Moves a small car out of a medium or large spot to make room
  def shuffle_medium(car)
    spot = %w[medium large].find { |type| relocate('small', type, 'small') }
    return parking_status unless spot

    park(car, spot)
    parking_status(car, spot)
  end

  # Moves a smaller car out of a large spot to make room
  def shuffle_large(car)
    freed = relocate('medium', 'large', 'medium') ||
            relocate('small', 'large', 'small') ||
            relocate('small', 'large', 'medium') ||
            shuffle_chain
    return parking_status unless freed

    park(car, 'large')
    parking_status(car, 'large')
  end

  # small car: medium -> small spot, then medium car: large -> medium spot
  def shuffle_chain
    return false unless spots_for('large').any? { |c| c[:size] == 'medium' }

    relocate('small', 'medium', 'small') && relocate('medium', 'large', 'medium')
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
end

class ParkingTicket
  SECONDS_PER_HOUR = 3600.0
  MAX_VALID_HOURS  = 24.0

  attr_reader :id, :license_plate, :car_size, :entry_time

  alias ticket_id id

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time || Time.now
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
  GRACE_PERIOD_HOURS = 0.25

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

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)
    return 0.0 unless valid_duration?(duration_hours)
    return 0.0 if duration_hours <= GRACE_PERIOD_HOURS

    total = duration_hours.ceil * RATES[size]
    [total, MAX_FEE[size]].min.to_f
  end

  private

  def valid_duration?(duration)
    duration.is_a?(Numeric) && duration.real? && duration.to_f.finite?
  end
end

class ParkingGarageManager
  attr_reader :garage

  def initialize(small_spots, medium_spots, large_spots)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    message = @garage.admit_car(plate, size)

    if message.include?('is parked at')
      ticket = ParkingTicket.new(plate, size)
      @active_tickets[normalize_plate(plate)] = ticket
      { success: true, message: message, ticket: ticket }
    else
      { success: false, message: message }
    end
  end

  def exit_car(plate)
    key    = normalize_plate(plate)
    ticket = @active_tickets[key]
    return { success: false, message: 'No active ticket found' } unless ticket

    # Rounding absorbs sub-second processing time so it can't add a billed hour
    duration = ticket.duration_hours.round(4)
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message  = @garage.exit_car(key)
    return { success: false, message: message } unless message.end_with?('exited')

    @active_tickets.delete(key)
    { success: true, message: message, fee: fee, duration_hours: duration.round(2) }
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

  def find_ticket(plate)
    @active_tickets[normalize_plate(plate)]
  end

  private

  def normalize_plate(plate)
    plate.to_s.strip
  end
end