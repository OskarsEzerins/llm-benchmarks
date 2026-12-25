require 'securerandom'

class ParkingGarage
  VALID_SIZES = %w[small medium large].freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small  = normalize_count(small)
    @medium = normalize_count(medium)
    @large  = normalize_count(large)

    @parking_spots = {
      small:  [],
      medium: [],
      large:  []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    return invalid_plate_message if plate.nil?

    size = normalize_size(car_size)
    return invalid_size_message if size.nil?

    car = { plate: plate, size: size }

    case size
    when 'small'
      return park(car, 'small')  if @small.positive?
      return park(car, 'medium') if @medium.positive?
      return park(car, 'large')  if @large.positive?
    when 'medium'
      return park(car, 'medium') if @medium.positive?
      return park(car, 'large')  if @large.positive?

      return shuffle_medium(car)
    when 'large'
      return park(car, 'large') if @large.positive?

      return shuffle_large(car)
    end

    no_space_message
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return no_space_message if plate.nil?

    VALID_SIZES.each do |spot_type|
      car = @parking_spots[spot_type].detect { |c| c[:plate] == plate }
      next if car.nil?

      @parking_spots[spot_type].delete(car)
      increment_spot(spot_type)
      return exit_status(plate)
    end

    exit_status(nil, plate)
  end

  def occupied_count
    @parking_spots.values.map(&:size).inject(0, :+)
  end

  def available_count
    @small + @medium + @large
  end

  def total_capacity
    @small + @medium + @large
  end

  def shuffle_medium(car)
    victim = @parking_spots[:large].detect { |c| c[:size] == 'medium' }
    return no_space_message if victim.nil?

    @parking_spots[:large].delete(victim)
    @parking_spots[:medium] << victim
    park(car, 'medium')
  end

  def shuffle_large(car)
    victim = @parking_spots[:large].detect { |c| c[:size] == 'medium' }
    return no_space_message if victim.nil?
    return no_space_message unless @medium.positive?

    @parking_spots[:large].delete(victim)
    @medium -= 1
    @parking_spots[:medium] << victim
    park(car, 'large')
  end

  def parking_status(plate, spot_type)
    "car with license plate no. #{plate} is parked at #{spot_type}"
  end

  def exit_status(plate = nil, searched_plate = nil)
    return "car with license plate no. #{plate} exited" if plate

    "No car with license plate no. #{searched_plate} found"
  end

  private

  def park(car, spot_type)
    @parking_spots[spot_type.to_sym] << car
    decrement_spot(spot_type)
    parking_status(car[:plate], spot_type)
  end

  def decrement_spot(spot_type)
    case spot_type
    when 'small'  then @small -= 1
    when 'medium' then @medium -= 1
    when 'large'  then @large -= 1
    end
  end

  def increment_spot(spot_type)
    case spot_type
    when 'small'  then @small += 1
    when 'medium' then @medium += 1
    when 'large'  then @large += 1
    end
  end

  def normalize_count(value)
    count = value.to_i
    count.negative? ? 0 : count
  end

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

  def invalid_plate_message
    'Invalid license plate'
  end

  def invalid_size_message
    'Invalid car size'
  end

  def no_space_message
    'No space available'
  end
end

class ParkingTicket
  EXPIRY_HOURS = 24

  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id           = generate_ticket_id
    @license_plate = license_plate.nil? ? nil : license_plate.to_s.strip
    @car_size     = car_size.nil? ? nil : car_size.to_s.strip.downcase
    @entry_time   = entry_time.is_a?(Time) ? entry_time : Time.now
  end

  def duration_hours
    ((Time.now - @entry_time) / 3600.0).to_f
  end

  def valid?
    duration = duration_hours
    return false if duration.negative?

    duration <= EXPIRY_HOURS
  end

  def expired?
    !valid?
  end

  def to_s
    "Ticket #{@id} (#{@license_plate})"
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
    size = normalize_size(car_size)
    return 0.0 if size.nil?

    duration = normalize_duration(duration_hours)
    return 0.0 if duration.nil?
    return 0.0 if duration <= GRACE_PERIOD_HOURS

    hours = duration.ceil
    hours = 1 if hours < 1

    total = hours * RATES[size]
    capped = [total, MAX_FEE[size]].min
    capped.to_f
  end

  def rate_for(car_size)
    RATES[normalize_size(car_size).to_s] || 0.0
  end

  def max_fee_for(car_size)
    MAX_FEE[normalize_size(car_size).to_s] || 0.0
  end

  private

  def normalize_size(car_size)
    return nil if car_size.nil?

    size = car_size.to_s.strip.downcase
    RATES.key?(size) ? size : nil
  end

  def normalize_duration(duration_hours)
    return nil if duration_hours.nil?
    return nil unless duration_hours.is_a?(Numeric) || duration_hours.to_s.match?(/\A-?\d+(\.\d+)?\z/)

    value = duration_hours.to_f
    return nil if value.nan? || value.infinite?
    return 0.0 if value.negative?

    value
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :tickets

  def initialize(*args, small_spots: nil, medium_spots: nil, large_spots: nil)
    small  = small_spots  || args[0] || 0
    medium = medium_spots || args[1] || 0
    large  = large_spots  || args[2] || 0

    @garage          = ParkingGarage.new(small, medium, large)
    @fee_calculator  = ParkingFeeCalculator.new
    @tickets         = {}
  end

  def admit_car(plate, size)
    message = @garage.admit_car(plate, size)

    if message.to_s.include?(' is parked at ')
      plate_key = key_for(plate)
      ticket = ParkingTicket.new(plate, size.nil? ? nil : size.to_s.strip.downcase)
      @tickets[plate_key] = ticket

      { success: true, message: message, ticket: ticket }
    else
      { success: false, message: message, ticket: nil }
    end
  end

  def exit_car(plate)
    plate_key = key_for(plate)
    ticket = @tickets[plate_key]

    return { success: false, message: "No car with license plate no. #{plate_key} found", fee: 0.0, duration_hours: 0.0 } if ticket.nil?

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result = @garage.exit_car(plate)
    @tickets.delete(plate_key)

    { success: true, message: result, fee: fee.to_f, duration_hours: duration.to_f }
  end

  def garage_status
    small_available  = @garage.small
    medium_available = @garage.medium
    large_available  = @garage.large

    {
      small_available:  small_available,
      medium_available: medium_available,
      large_available:  large_available,
      total_occupied:   @garage.occupied_count,
      total_available:  small_available + medium_available + large_available,
      total_spots:      @garage.total_capacity,
      active_tickets:   @tickets.size
    }
  end

  def find_ticket(plate)
    @tickets[key_for(plate)]
  end

  def active_tickets
    @tickets.values
  end

  def total_active_tickets
    @tickets.size
  end

  private

  def key_for(plate)
    plate.nil? ? '' : plate.to_s.strip
  end
end