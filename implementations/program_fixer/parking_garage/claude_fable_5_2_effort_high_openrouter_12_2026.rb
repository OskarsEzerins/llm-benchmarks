require 'securerandom'

class ParkingGarage
  VALID_SIZES      = %w[small medium large].freeze
  NO_SPACE_MESSAGE = 'No space available'.freeze
  NOT_FOUND_MESSAGE = 'Car not found'.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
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
    return parking_status if plate.empty? || size.nil?

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small.positive?
        park(car, 'small')
      elsif @medium.positive?
        park(car, 'medium')
      elsif @large.positive?
        park(car, 'large')
      else
        parking_status
      end
    when 'medium'
      if @medium.positive?
        park(car, 'medium')
      elsif @large.positive?
        park(car, 'large')
      else
        shuffle_medium(car)
      end
    when 'large'
      if @large.positive?
        park(car, 'large')
      else
        shuffle_large(car)
      end
    else
      parking_status
    end
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return exit_status if plate.empty?

    VALID_SIZES.each do |spot_type|
      spots = @parking_spots[spot_key(spot_type)]
      index = spots.index { |c| c[:plate] == plate }
      next unless index

      spots.delete_at(index)
      adjust_count(spot_type, 1)
      return exit_status(plate)
    end

    exit_status
  end

  # Try to make room for a medium car by moving a small car that is
  # occupying a medium/large spot into a free small spot.
  def shuffle_medium(car)
    return parking_status unless car.is_a?(Hash)
    return parking_status unless @small.positive?

    %w[medium large].each do |spot_type|
      small_car = find_car(spot_type, 'small')
      next unless small_car

      move_car(small_car, spot_type, 'small')
      return park(car, spot_type)
    end

    parking_status
  end

  # Try to make room for a large car by moving a smaller car that is
  # occupying a large spot into a free smaller spot.
  def shuffle_large(car)
    return parking_status unless car.is_a?(Hash)

    medium_car = find_car('large', 'medium')
    if medium_car && @medium.positive?
      move_car(medium_car, 'large', 'medium')
      return park(car, 'large')
    end

    small_car = find_car('large', 'small')
    if small_car
      target = if @small.positive?
                 'small'
               elsif @medium.positive?
                 'medium'
               end

      if target
        move_car(small_car, 'large', target)
        return park(car, 'large')
      end
    end

    # Chain shuffle: free a medium spot by moving a small car out of it,
    # then move the medium car out of the large spot.
    displaced_small = find_car('medium', 'small')
    if medium_car && displaced_small && @small.positive?
      move_car(displaced_small, 'medium', 'small')
      move_car(medium_car, 'large', 'medium')
      return park(car, 'large')
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      NO_SPACE_MESSAGE
    end
  end

  def exit_status(plate = nil)
    if plate
      "car with license plate no. #{plate} exited"
    else
      NOT_FOUND_MESSAGE
    end
  end

  private

  def normalize_count(value)
    count = value.respond_to?(:to_i) ? value.to_i : 0
    count.negative? ? 0 : count
  rescue StandardError
    0
  end

  def normalize_plate(license_plate_no)
    license_plate_no.to_s.strip
  end

  def normalize_size(car_size)
    return nil if car_size.nil?

    size = car_size.to_s.strip.downcase
    VALID_SIZES.include?(size) ? size : nil
  end

  def spot_key(spot_type)
    :"#{spot_type}_spot"
  end

  def adjust_count(spot_type, delta)
    case spot_type.to_s
    when 'small'  then @small  += delta
    when 'medium' then @medium += delta
    when 'large'  then @large  += delta
    end
  end

  def park(car, spot_type)
    @parking_spots[spot_key(spot_type)] << car
    adjust_count(spot_type, -1)
    parking_status(car, spot_type)
  end

  def find_car(spot_type, size)
    @parking_spots[spot_key(spot_type)].find { |c| c[:size] == size }
  end

  def move_car(car, from_type, to_type)
    from_spots = @parking_spots[spot_key(from_type)]
    index = from_spots.index { |c| c.equal?(car) }
    return unless index

    from_spots.delete_at(index)
    adjust_count(from_type, 1)
    @parking_spots[spot_key(to_type)] << car
    adjust_count(to_type, -1)
  end
end

class ParkingTicket
  VALIDITY_HOURS = 24

  attr_reader :id, :license_plate, :car_size, :entry_time

  alias ticket_id id
  alias license_plate_no license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time.is_a?(Time) ? entry_time : Time.now
  end

  def duration_hours
    hours = (Time.now - @entry_time) / 3600.0
    hours.negative? ? 0.0 : hours
  end

  def valid?
    duration_hours <= VALIDITY_HOURS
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

  HOURLY_RATES   = RATES
  DAILY_MAXIMUMS = MAX_FEE

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.strip.downcase
    rate = RATES[size]
    return 0.0 unless rate
    return 0.0 unless duration_hours.is_a?(Numeric) && duration_hours.real?

    duration = duration_hours.to_f
    return 0.0 if duration.nan? || duration.negative?
    return 0.0 if duration <= GRACE_PERIOD_HOURS

    max_fee = MAX_FEE[size]
    return max_fee if duration.infinite?

    total = duration.ceil * rate
    [total, max_fee].min.to_f
  rescue StandardError
    0.0
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots, medium_spots, large_spots)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(license_plate, car_size)
    plate = normalize_plate(license_plate)
    size  = car_size.to_s.strip.downcase

    # A car that already holds an active ticket cannot be admitted again.
    if !plate.empty? && @active_tickets.key?(plate)
      return {
        success: false,
        message: "car with license plate no. #{plate} is already parked"
      }
    end

    message = @garage.admit_car(plate, size)

    if message.is_a?(String) && message != ParkingGarage::NO_SPACE_MESSAGE
      ticket = ParkingTicket.new(plate, size)
      @active_tickets[plate] = ticket
      { success: true, message: message, ticket: ticket }
    else
      { success: false, message: message || ParkingGarage::NO_SPACE_MESSAGE }
    end
  end

  def exit_car(license_plate)
    plate  = normalize_plate(license_plate)
    ticket = @active_tickets[plate]
    return { success: false, message: ParkingGarage::NOT_FOUND_MESSAGE } unless ticket

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f
    message  = @garage.exit_car(plate)

    @active_tickets.delete(plate)

    if message == ParkingGarage::NOT_FOUND_MESSAGE
      return { success: false, message: message }
    end

    { success: true, message: message, fee: fee, duration_hours: duration.round(2) }
  end

  def garage_status
    occupied = @garage.parking_spots.values.sum(&:size)

    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   occupied,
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