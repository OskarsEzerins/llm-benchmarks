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
    return 'Invalid license plate' if plate.nil?

    size = normalize_size(car_size)
    return 'Invalid car size' if size.nil?

    return "Car with license plate no. #{plate} is already in garage" if car_parked?(plate)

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
    return 'Invalid license plate' if plate.nil?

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
    if @small > 0
      small_in_medium = @parking_spots[:medium_spot].find { |c| c[:size] == 'small' }
      if small_in_medium
        @parking_spots[:medium_spot].delete(small_in_medium)
        @parking_spots[:small_spot] << small_in_medium
        @small -= 1
        @parking_spots[:medium_spot] << kar
        return parking_status(kar, 'medium')
      end

      small_in_large = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
      if small_in_large
        @parking_spots[:large_spot].delete(small_in_large)
        @parking_spots[:small_spot] << small_in_large
        @small -= 1
        @parking_spots[:large_spot] << kar
        return parking_status(kar, 'large')
      end
    end

    parking_status
  end

  def shuffle_large(kar)
    if @medium > 0
      first_medium = @parking_spots[:large_spot].find { |c| c[:size] == 'medium' }
      if first_medium
        @parking_spots[:large_spot].delete(first_medium)
        @parking_spots[:medium_spot] << first_medium
        @medium -= 1
        @parking_spots[:large_spot] << kar
        return parking_status(kar, 'large')
      end
    end

    small_in_large = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
    if small_in_large
      if @small > 0
        @parking_spots[:large_spot].delete(small_in_large)
        @parking_spots[:small_spot] << small_in_large
        @small -= 1
        @parking_spots[:large_spot] << kar
        return parking_status(kar, 'large')
      elsif @medium > 0
        @parking_spots[:large_spot].delete(small_in_large)
        @parking_spots[:medium_spot] << small_in_large
        @medium -= 1
        @parking_spots[:large_spot] << kar
        return parking_status(kar, 'large')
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
    plate ? "car with license plate no. #{plate} exited" : 'Car not found'
  end

  private

  def normalize_plate(license_plate_no)
    return nil if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    plate.empty? ? nil : plate
  end

  def normalize_size(car_size)
    return nil if car_size.nil?

    size = car_size.to_s.strip.downcase
    VALID_SIZES.include?(size) ? size : nil
  end

  def car_parked?(plate)
    @parking_spots.values.flatten.any? { |c| c[:plate] == plate }
  end
end

class ParkingTicket
  MAX_VALID_HOURS = 24.0

  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time || Time.now
  end

  def duration_hours
    [((Time.now - @entry_time) / 3600.0), 0.0].max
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
    return 0.0 if car_size.nil? || duration_hours.nil?

    size = car_size.to_s.strip.downcase
    rate = RATES[size]
    max_fee = MAX_FEE[size]
    return 0.0 if rate.nil? || max_fee.nil?

    duration = parse_duration(duration_hours)
    return 0.0 if duration.nil? || duration <= GRACE_PERIOD_HOURS

    hours = duration.ceil
    total = hours * rate
    [total, max_fee].min.to_f
  end

  private

  def parse_duration(duration_hours)
    return nil if duration_hours.is_a?(String) && duration_hours.strip.empty?

    duration = Float(duration_hours)
    return nil if duration.nan? || !duration.finite? || duration.negative?

    duration
  rescue ArgumentError, TypeError
    nil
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
    return { success: false, message: 'Invalid license plate' } if normalized_plate.nil?

    normalized_size = size.nil? ? nil : size.to_s.strip.downcase
    verdict = @garage.admit_car(normalized_plate, normalized_size)

    if verdict.include?('is parked at')
      ticket = ParkingTicket.new(normalized_plate, normalized_size)
      @active_tickets[normalized_plate] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict }
    end
  end

  def exit_car(plate)
    normalized_plate = normalize_plate(plate)
    return { success: false, message: 'Invalid license plate' } if normalized_plate.nil?

    ticket = @active_tickets[normalized_plate]
    return { success: false, message: 'Ticket not found' } unless ticket

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result = @garage.exit_car(normalized_plate)

    @active_tickets.delete(normalized_plate)
    { success: true, message: result, fee: fee, duration_hours: duration }
  end

  def garage_status
    small_avail  = @garage.small
    medium_avail = @garage.medium
    large_avail  = @garage.large
    total_avail  = small_avail + medium_avail + large_avail
    total_occ    = @garage.parking_spots.values.sum(&:size)

    {
      small_available:  small_avail,
      medium_available: medium_avail,
      large_available:  large_avail,
      total_occupied:   total_occ,
      total_available:  total_avail
    }
  end

  def find_ticket(plate)
    normalized_plate = normalize_plate(plate)
    return nil if normalized_plate.nil?

    @active_tickets[normalized_plate]
  end

  private

  def normalize_plate(plate)
    return nil if plate.nil?

    str = plate.to_s.strip
    str.empty? ? nil : str
  end
end