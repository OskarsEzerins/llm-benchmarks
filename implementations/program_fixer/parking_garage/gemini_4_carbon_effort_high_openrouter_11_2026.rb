require 'securerandom'

class ParkingGarage
  VALID_SIZES = %w[small medium large].freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small = 0, medium = 0, large = 0)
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
    return 'Invalid license plate' if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    return 'Invalid license plate' if plate.empty?
    return 'Invalid car size' if car_size.nil?

    size = car_size.to_s.strip.downcase
    return 'Invalid car size' unless VALID_SIZES.include?(size)

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small > 0
        @parking_spots[:small_spot] << car
        @small -= 1
        parking_status(car, 'small')
      elsif @medium > 0
        @parking_spots[:medium_spot] << car
        @medium -= 1
        parking_status(car, 'medium')
      elsif @large > 0
        @parking_spots[:large_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        parking_status
      end

    when 'medium'
      if @medium > 0
        @parking_spots[:medium_spot] << car
        @medium -= 1
        parking_status(car, 'medium')
      elsif @large > 0
        @parking_spots[:large_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        shuffle_medium(car)
      end

    when 'large'
      if @large > 0
        @parking_spots[:large_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        shuffle_large(car)
      end
    end
  end

  def exit_car(license_plate_no)
    return exit_status if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    return exit_status if plate.empty?

    small_idx  = @parking_spots[:small_spot].index  { |c| c[:plate] == plate }
    medium_idx = @parking_spots[:medium_spot].index { |c| c[:plate] == plate }
    large_idx  = @parking_spots[:large_spot].index  { |c| c[:plate] == plate }

    if small_idx
      @parking_spots[:small_spot].delete_at(small_idx)
      @small += 1
      exit_status(plate)
    elsif medium_idx
      @parking_spots[:medium_spot].delete_at(medium_idx)
      @medium += 1
      exit_status(plate)
    elsif large_idx
      @parking_spots[:large_spot].delete_at(large_idx)
      @large += 1
      exit_status(plate)
    else
      exit_status
    end
  end

  def shuffle_medium(car)
    return parking_status unless @small > 0

    where = nil
    idx = @parking_spots[:medium_spot].index { |c| c[:size] == 'small' }
    if idx
      where = :medium_spot
    else
      idx = @parking_spots[:large_spot].index { |c| c[:size] == 'small' }
      where = :large_spot if idx
    end

    return parking_status unless where

    victim = @parking_spots[where].delete_at(idx)
    @parking_spots[:small_spot] << victim
    @small -= 1
    @parking_spots[where] << car
    parking_status(car, where.to_s.sub('_spot', ''))
  end

  def shuffle_large(car)
    medium_idx = @parking_spots[:large_spot].index { |c| c[:size] == 'medium' }
    if medium_idx && @medium > 0
      medium_car = @parking_spots[:large_spot].delete_at(medium_idx)
      @parking_spots[:medium_spot] << medium_car
      @parking_spots[:large_spot] << car
      @medium -= 1
      return parking_status(car, 'large')
    end

    small_idx = @parking_spots[:large_spot].index { |c| c[:size] == 'small' }
    if small_idx && @small > 0
      small_car = @parking_spots[:large_spot].delete_at(small_idx)
      @parking_spots[:small_spot] << small_car
      @parking_spots[:large_spot] << car
      @small -= 1
      return parking_status(car, 'large')
    elsif small_idx && @medium > 0
      small_car = @parking_spots[:large_spot].delete_at(small_idx)
      @parking_spots[:medium_spot] << small_car
      @parking_spots[:large_spot] << car
      @medium -= 1
      return parking_status(car, 'large')
    end

    small_in_med_idx = @parking_spots[:medium_spot].index { |c| c[:size] == 'small' }
    if medium_idx && small_in_med_idx && @small > 0
      small_car = @parking_spots[:medium_spot].delete_at(small_in_med_idx)
      @parking_spots[:small_spot] << small_car
      @small -= 1

      medium_car = @parking_spots[:large_spot].delete_at(medium_idx)
      @parking_spots[:medium_spot] << medium_car
      @parking_spots[:large_spot] << car
      return parking_status(car, 'large')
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
end

class ParkingTicket
  VALID_SIZES = %w[small medium large].freeze

  attr_reader :id, :license_plate, :car_size, :entry_time
  alias ticket_id id

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.nil? ? '' : license_plate.to_s.strip
    @car_size      = car_size.nil? ? '' : car_size.to_s.strip.downcase
    @entry_time    = entry_time.is_a?(Time) ? entry_time : Time.now
  end

  def duration_hours(current_time = Time.now)
    end_time = current_time.is_a?(Time) ? current_time : Time.now
    [(end_time - @entry_time) / 3600.0, 0.0].max
  end

  def valid?
    !@license_plate.empty? && VALID_SIZES.include?(@car_size) && duration_hours <= 24.0
  end

  def expired?
    duration_hours > 24.0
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
    return 0.0 if car_size.nil?

    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)
    return 0.0 unless duration_hours.is_a?(Numeric)
    return 0.0 if duration_hours.respond_to?(:finite?) && !duration_hours.finite?
    return 0.0 if duration_hours <= GRACE_PERIOD_HOURS

    hours = duration_hours.ceil
    total = (hours * RATES[size]).to_f
    [total, MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    if plate.nil? || plate.to_s.strip.empty?
      return { success: false, message: 'Invalid license plate' }
    end

    if size.nil? || !ParkingGarage::VALID_SIZES.include?(size.to_s.strip.downcase)
      return { success: false, message: 'Invalid car size' }
    end

    normalized_plate = plate.to_s.strip
    normalized_size  = size.to_s.strip.downcase
    verdict          = @garage.admit_car(normalized_plate, normalized_size)

    if verdict.include?('is parked at')
      ticket = ParkingTicket.new(normalized_plate, normalized_size)
      @active_tickets[normalized_plate] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict }
    end
  end

  def exit_car(plate)
    if plate.nil? || plate.to_s.strip.empty?
      return { success: false, message: 'Invalid license plate' }
    end

    normalized_plate = plate.to_s.strip
    ticket = @active_tickets[normalized_plate]
    unless ticket
      return { success: false, message: "Car with license plate no. #{normalized_plate} not found" }
    end

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result   = @garage.exit_car(normalized_plate)

    @active_tickets.delete(normalized_plate)
    { success: true, message: result, fee: fee, duration_hours: duration }
  end

  def garage_status
    occupied  = @garage.parking_spots.values.sum(&:size)
    available = @garage.small + @garage.medium + @garage.large

    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   occupied,
      total_available:  available
    }
  end

  def find_ticket(plate)
    return nil if plate.nil?

    normalized_plate = plate.to_s.strip
    return nil if normalized_plate.empty?

    @active_tickets[normalized_plate]
  end
end