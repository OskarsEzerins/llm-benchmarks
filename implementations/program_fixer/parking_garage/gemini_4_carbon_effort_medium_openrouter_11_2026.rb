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
    plate = normalize_plate(license_plate_no)
    size  = normalize_size(car_size)

    return 'Invalid license plate' if plate.nil?
    return 'Invalid car size' if size.nil?
    return "car with license plate no. #{plate} is already parked" if find_car_by_plate(plate)

    kar = { plate: plate, size: size }

    case size
    when 'small'
      if @small > 0
        @parking_spots[:small_spot] << kar
        @small -= 1
        parking_status(kar, 'small')
      elsif @medium > 0
        @parking_spots[:medium_spot] << kar
        @medium -= 1
        parking_status(kar, 'medium')
      elsif @large > 0
        @parking_spots[:large_spot] << kar
        @large -= 1
        parking_status(kar, 'large')
      else
        parking_status
      end

    when 'medium'
      if @medium > 0
        @parking_spots[:medium_spot] << kar
        @medium -= 1
        parking_status(kar, 'medium')
      elsif @large > 0
        @parking_spots[:large_spot] << kar
        @large -= 1
        parking_status(kar, 'large')
      else
        shuffle_medium(kar)
      end

    when 'large'
      if @large > 0
        @parking_spots[:large_spot] << kar
        @large -= 1
        parking_status(kar, 'large')
      else
        shuffle_large(kar)
      end
    end
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return exit_status if plate.nil?

    small_car  = @parking_spots[:small_spot].find  { |c| c[:plate] == plate }
    medium_car = @parking_spots[:medium_spot].find { |c| c[:plate] == plate }
    large_car  = @parking_spots[:large_spot].find  { |c| c[:plate] == plate }

    if small_car
      @parking_spots[:small_spot].delete(small_car)
      @small += 1
      exit_status(plate)
    elsif medium_car
      @parking_spots[:medium_spot].delete(medium_car)
      @medium += 1
      exit_status(plate)
    elsif large_car
      @parking_spots[:large_spot].delete(large_car)
      @large += 1
      exit_status(plate)
    else
      exit_status
    end
  end

  def shuffle_medium(kar)
    return parking_status unless @small > 0

    victim = @parking_spots[:medium_spot].find { |c| c[:size] == 'small' }
    where  = :medium_spot

    unless victim
      victim = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
      where  = :large_spot
    end

    return parking_status unless victim

    @parking_spots[where].delete(victim)
    @parking_spots[:small_spot] << victim
    @small -= 1
    @parking_spots[where] << kar
    parking_status(kar, where.to_s.sub('_spot', ''))
  end

  def shuffle_large(kar)
    medium_in_large = @parking_spots[:large_spot].find { |c| c[:size] == 'medium' }
    if medium_in_large && @medium > 0
      @parking_spots[:large_spot].delete(medium_in_large)
      @parking_spots[:medium_spot] << medium_in_large
      @medium -= 1
      @parking_spots[:large_spot] << kar
      return parking_status(kar, 'large')
    end

    small_in_large = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
    if small_in_large && @small > 0
      @parking_spots[:large_spot].delete(small_in_large)
      @parking_spots[:small_spot] << small_in_large
      @small -= 1
      @parking_spots[:large_spot] << kar
      return parking_status(kar, 'large')
    end

    if small_in_large && @medium > 0
      @parking_spots[:large_spot].delete(small_in_large)
      @parking_spots[:medium_spot] << small_in_large
      @medium -= 1
      @parking_spots[:large_spot] << kar
      return parking_status(kar, 'large')
    end

    small_in_medium = @parking_spots[:medium_spot].find { |c| c[:size] == 'small' }
    if medium_in_large && small_in_medium && @small > 0
      @parking_spots[:medium_spot].delete(small_in_medium)
      @parking_spots[:small_spot] << small_in_medium
      @small -= 1

      @parking_spots[:large_spot].delete(medium_in_large)
      @parking_spots[:medium_spot] << medium_in_large

      @parking_spots[:large_spot] << kar
      return parking_status(kar, 'large')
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

  def total_occupied
    @parking_spots.values.sum(&:size)
  end

  private

  def normalize_plate(plate)
    return nil if plate.nil?

    cleaned = plate.to_s.strip
    cleaned.empty? ? nil : cleaned
  end

  def normalize_size(size)
    return nil if size.nil?

    cleaned = size.to_s.strip.downcase
    VALID_SIZES.include?(cleaned) ? cleaned : nil
  end

  def find_car_by_plate(plate)
    @parking_spots.values.flatten.find { |c| c[:plate] == plate }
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

  def duration_hours
    [(Time.now - @entry_time) / 3600.0, 0.0].max
  end

  def valid?
    !@license_plate.empty? &&
      VALID_SIZES.include?(@car_size) &&
      duration_hours <= 24.0
  end

  def expired?
    !valid?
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
    return 0.0 if car_size.nil? || !duration_hours.is_a?(Numeric)
    return 0.0 if duration_hours.respond_to?(:nan?) && (duration_hours.nan? || duration_hours.infinite?)

    size = car_size.to_s.strip.downcase
    rate = RATES[size]
    return 0.0 unless rate
    return 0.0 if duration_hours <= GRACE_PERIOD_HOURS

    hours = duration_hours.ceil
    total = (hours * rate).to_f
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
    normalized_plate = normalize_plate(plate)
    normalized_size  = normalize_size(size)

    if normalized_plate.nil?
      return { success: false, message: 'Invalid license plate', ticket: nil }
    end

    if normalized_size.nil?
      return { success: false, message: 'Invalid car size', ticket: nil }
    end

    if @active_tickets.key?(normalized_plate)
      return {
        success: false,
        message: "car with license plate no. #{normalized_plate} is already parked",
        ticket: nil
      }
    end

    verdict = @garage.admit_car(normalized_plate, normalized_size)

    if verdict.include?('is parked at')
      ticket = ParkingTicket.new(normalized_plate, normalized_size)
      @active_tickets[normalized_plate] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict, ticket: nil }
    end
  end

  def exit_car(plate)
    normalized_plate = normalize_plate(plate)
    if normalized_plate.nil?
      return { success: false, message: 'Invalid license plate', fee: 0.0, duration_hours: 0.0 }
    end

    ticket = @active_tickets[normalized_plate]
    unless ticket
      return {
        success: false,
        message: 'Car not found',
        fee: 0.0,
        duration_hours: 0.0
      }
    end

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result   = @garage.exit_car(normalized_plate)

    @active_tickets.delete(normalized_plate)
    {
      success: true,
      message: result,
      fee: fee,
      duration_hours: duration
    }
  end

  def garage_status
    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   @garage.total_occupied,
      total_available:  @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(plate)
    normalized_plate = normalize_plate(plate)
    return nil if normalized_plate.nil?

    @active_tickets.fetch(normalized_plate, nil)
  end

  private

  def normalize_plate(plate)
    return nil if plate.nil?

    cleaned = plate.to_s.strip
    cleaned.empty? ? nil : cleaned
  end

  def normalize_size(size)
    return nil if size.nil?

    cleaned = size.to_s.strip.downcase
    ParkingGarage::VALID_SIZES.include?(cleaned) ? cleaned : nil
  end
end