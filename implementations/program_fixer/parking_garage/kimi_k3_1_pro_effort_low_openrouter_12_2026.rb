require 'securerandom'

class ParkingGarage
  VALID_SIZES = %w[small medium large].freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small  = [small.to_i, 0].max
    @medium = [medium.to_i, 0].max
    @large  = [large.to_i, 0].max

    @parking_spots = {
      tiny_spot: [],
      mid_spot: [],
      grande_spot: []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s.strip
    size = car_size.to_s.strip.downcase

    return parking_status if plate.empty? || !VALID_SIZES.include?(size)

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small.positive?
        @parking_spots[:tiny_spot] << car
        @small -= 1
        parking_status(car, 'small')
      elsif @medium.positive?
        @parking_spots[:mid_spot] << car
        @medium -= 1
        parking_status(car, 'medium')
      elsif @large.positive?
        @parking_spots[:grande_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        parking_status
      end
    when 'medium'
      if @medium.positive?
        @parking_spots[:mid_spot] << car
        @medium -= 1
        parking_status(car, 'medium')
      elsif @large.positive?
        @parking_spots[:grande_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        shuffle_medium(car)
      end
    when 'large'
      if @large.positive?
        @parking_spots[:grande_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        shuffle_large(car)
      end
    end
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s.strip

    small_car = @parking_spots[:tiny_spot].find { |car| car[:plate] == plate }
    medium_car = @parking_spots[:mid_spot].find { |car| car[:plate] == plate }
    large_car = @parking_spots[:grande_spot].find { |car| car[:plate] == plate }

    if small_car
      @parking_spots[:tiny_spot].delete(small_car)
      @small += 1
      exit_status(plate)
    elsif medium_car
      @parking_spots[:mid_spot].delete(medium_car)
      @medium += 1
      exit_status(plate)
    elsif large_car
      @parking_spots[:grande_spot].delete(large_car)
      @large += 1
      exit_status(plate)
    else
      exit_status
    end
  end

  def shuffle_medium(_car)
    parking_status
  end

  def shuffle_large(car)
    medium_car = @parking_spots[:grande_spot].find { |parked| parked[:size] == 'medium' }

    if medium_car && @medium.positive?
      @parking_spots[:grande_spot].delete(medium_car)
      @parking_spots[:mid_spot] << medium_car
      @medium -= 1
      @parking_spots[:grande_spot] << car
      parking_status(car, 'large')
    else
      parking_status
    end
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      'No space available'
    end
  end

  def exit_status(plate = nil)
    if plate && !plate.empty?
      "car with license plate no. #{plate} exited"
    else
      'No car found'
    end
  end
end

class ParkingTicket
  attr_reader :id, :license_plate, :entry_time, :car_size

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = license_plate.to_s
    @car_size = car_size.to_s.strip.downcase
    @entry_time = entry_time
  end

  def license_plate_no
    @license_plate
  end

  def duration_hours
    [(Time.now - @entry_time) / 3600.0, 0.0].max
  end

  def valid?
    duration_hours <= 24.0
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
    duration = Float(duration_hours)

    return 0.0 unless RATES.key?(size)
    return 0.0 unless duration.finite? && duration.positive?
    return 0.0 if duration <= GRACE_PERIOD_HOURS

    billable_hours = duration.ceil
    fee = billable_hours * RATES[size]
    [fee, MAX_FEE[size]].min.to_f
  rescue ArgumentError, TypeError
    0.0
  end
end

class ParkingGarageManager
  attr_reader :garage, :active_tickets

  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0, **options)
    small_spots = options[:small_spots] if options.key?(:small_spots)
    medium_spots = options[:medium_spots] if options.key?(:medium_spots)
    large_spots = options[:large_spots] if options.key?(:large_spots)

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    normalized_plate = plate.to_s.strip
    normalized_size = size.to_s.strip.downcase

    unless valid_admission?(normalized_plate, normalized_size)
      return { success: false, message: 'Invalid license plate or car size' }
    end

    if @active_tickets.key?(normalized_plate)
      return { success: false, message: 'Car is already parked' }
    end

    result = @garage.admit_car(normalized_plate, normalized_size)

    if result.include?('is parked at')
      ticket = ParkingTicket.new(normalized_plate, normalized_size)
      @active_tickets[normalized_plate] = ticket
      { success: true, message: result, ticket: ticket }
    else
      { success: false, message: result }
    end
  end

  def exit_car(plate)
    normalized_plate = plate.to_s.strip
    ticket = @active_tickets[normalized_plate]

    unless ticket
      return { success: false, message: 'No active ticket found' }
    end

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result = @garage.exit_car(normalized_plate)
    @active_tickets.delete(normalized_plate)

    {
      success: true,
      message: result,
      fee: fee.to_f,
      duration_hours: duration
    }
  end

  def garage_status
    {
      small_available: @garage.small,
      medium_available: @garage.medium,
      large_available: @garage.large,
      total_occupied: @active_tickets.size,
      total_available: @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(plate)
    @active_tickets[plate.to_s.strip]
  end

  private

  def valid_admission?(plate, size)
    !plate.empty? && ParkingGarage::VALID_SIZES.include?(size)
  end
end