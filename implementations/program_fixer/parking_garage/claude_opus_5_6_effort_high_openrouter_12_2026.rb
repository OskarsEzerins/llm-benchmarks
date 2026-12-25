require 'securerandom'

class ParkingGarage
  SPOT_PREFERENCES = {
    'small'  => %w[small medium large],
    'medium' => %w[medium large],
    'large'  => %w[large]
  }.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    # Number of spots currently available for each spot type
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

    return parking_status if plate.empty? || !SPOT_PREFERENCES.key?(size)
    return "car with license plate no. #{plate} is already parked" if parked?(plate)

    car  = { plate: plate, size: size }
    spot = SPOT_PREFERENCES[size].find { |type| available?(type) }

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

    %w[small medium large].each do |spot|
      car = spots_for(spot).find { |c| c[:plate] == plate }
      next unless car

      remove(car, spot)
      return exit_status(plate)
    end

    exit_status(plate, false)
  end

  private

  # Frees a medium or large spot by moving a small car into a small spot
  def shuffle_medium(car)
    %w[medium large].each do |spot|
      next unless move_car('small', spot, 'small')

      park(car, spot)
      return parking_status(car, spot)
    end

    parking_status
  end

  # Frees a large spot by moving a smaller car into a spot that fits it
  def shuffle_large(car)
    if free_large_spot
      park(car, 'large')
      parking_status(car, 'large')
    else
      parking_status
    end
  end

  def free_large_spot
    return true if move_car('medium', 'large', 'medium')
    return true if move_car('small', 'large', 'small')
    return true if move_car('small', 'large', 'medium')

    # A medium car may still fit if a small car first vacates a medium spot
    return false unless spots_for('large').any? { |c| c[:size] == 'medium' }

    move_car('small', 'medium', 'small') && move_car('medium', 'large', 'medium')
  end

  def move_car(size, from, to)
    return false unless available?(to)

    car = spots_for(from).find { |c| c[:size] == size }
    return false unless car

    remove(car, from)
    park(car, to)
    true
  end

  def park(car, spot)
    spots_for(spot) << car
    adjust_available(spot, -1)
  end

  def remove(car, spot)
    spots_for(spot).delete(car)
    adjust_available(spot, 1)
  end

  def adjust_available(spot, change)
    case spot
    when 'small'  then @small  += change
    when 'medium' then @medium += change
    when 'large'  then @large  += change
    end
  end

  def available?(spot)
    case spot
    when 'small'  then @small.positive?
    when 'medium' then @medium.positive?
    when 'large'  then @large.positive?
    else false
    end
  end

  def spots_for(spot)
    @parking_spots[:"#{spot}_spot"]
  end

  def parked?(plate)
    @parking_spots.values.any? { |cars| cars.any? { |c| c[:plate] == plate } }
  end

  def parking_status(car = nil, spot = nil)
    if car && spot
      "car with license plate no. #{car[:plate]} is parked at #{spot}"
    else
      'No space available'
    end
  end

  def exit_status(plate = nil, found = true)
    return 'car not found' if plate.nil?

    if found
      "car with license plate no. #{plate} exited"
    else
      "car with license plate no. #{plate} not found"
    end
  end
end

class ParkingTicket
  EXPIRY_HOURS = 24.0
  SECONDS_PER_HOUR = 3600.0

  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time
  end

  def duration_hours
    [(Time.now - @entry_time) / SECONDS_PER_HOUR, 0.0].max
  end

  def valid?
    duration_hours <= EXPIRY_HOURS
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
    return 0.0 unless valid_duration?(duration_hours)
    return 0.0 if duration_hours <= GRACE_PERIOD_HOURS

    total = duration_hours.ceil * RATES[size]
    [total, MAX_FEE[size]].min.to_f
  end

  private

  def valid_duration?(duration)
    duration.is_a?(Numeric) && duration.real? && duration.finite? && duration >= 0
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(license_plate, car_size)
    plate   = normalize_plate(license_plate)
    message = @garage.admit_car(plate, car_size)

    if message.match?(/is parked at (small|medium|large)\z/)
      ticket = ParkingTicket.new(plate, car_size)
      @active_tickets[plate] = ticket
      { success: true, message: message, ticket: ticket }
    else
      { success: false, message: message }
    end
  end

  def exit_car(license_plate)
    plate  = normalize_plate(license_plate)
    ticket = @active_tickets[plate]

    unless ticket
      message = plate.empty? ? 'car not found' : "car with license plate no. #{plate} not found"
      return { success: false, message: message }
    end

    # Rounded so that a few elapsed seconds do not bill an additional hour
    duration = ticket.duration_hours.round(2)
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
      total_occupied:   @garage.parking_spots.values.sum(&:size),
      total_available:  @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(license_plate)
    @active_tickets[normalize_plate(license_plate)]
  end

  private

  def normalize_plate(license_plate)
    license_plate.to_s.strip
  end
end