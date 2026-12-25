require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large, :total_small, :total_medium, :total_large

  def initialize(small, medium, large)
    @small = [small.to_i, 0].max
    @medium = [medium.to_i, 0].max
    @large = [large.to_i, 0].max
    @total_small = @small
    @total_medium = @medium
    @total_large = @large
    @parking_spots = { small: [], medium: [], large: [] }
  end

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s
    size = car_size.to_s.downcase.strip
    car = { plate: plate, size: size }

    case size
    when 'small'
      spot = [:small, :medium, :large].find { |s| available_count(s) > 0 }
      return no_space_message unless spot
      park(car, spot)
    when 'medium'
      spot = [:medium, :large].find { |s| available_count(s) > 0 }
      return no_space_message unless spot
      park(car, spot)
    when 'large'
      if @large > 0
        park(car, :large)
      elsif shuffle_large_for(car)
        park(car, :large)
      else
        no_space_message
      end
    else
      no_space_message
    end
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s

    [:small, :medium, :large].each do |spot|
      index = @parking_spots[spot].index { |c| c[:plate] == plate }
      next unless index

      @parking_spots[spot].delete_at(index)
      increment_available(spot)
      return "car with license plate no. #{plate} exited"
    end

    "car with license plate no. #{plate} not found"
  end

  private

  def available_count(spot)
    case spot
    when :small then @small
    when :medium then @medium
    when :large then @large
    else 0
    end
  end

  def increment_available(spot)
    case spot
    when :small then @small += 1
    when :medium then @medium += 1
    when :large then @large += 1
    end
  end

  def park(car, spot)
    @parking_spots[spot] << car

    case spot
    when :small then @small -= 1
    when :medium then @medium -= 1
    when :large then @large -= 1
    end

    "car with license plate no. #{car[:plate]} is parked at #{spot}"
  end

  def no_space_message
    "No space available"
  end

  def shuffle_large_for(car)
    return false unless @large <= 0 && @medium > 0

    index = @parking_spots[:large].index { |c| c[:size] == 'medium' }
    return false unless index

    victim = @parking_spots[:large].delete_at(index)
    @parking_spots[:medium] << victim
    @medium -= 1
    @large += 1
    true
  end
end

class ParkingTicket
  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = SecureRandom.uuid
    @license_plate = license_plate.to_s
    @car_size = car_size.to_s.downcase.strip
    @entry_time = entry_time.nil? ? Time.now : entry_time
  end

  def duration_hours
    return 0.0 unless @entry_time.is_a?(Time)
    (Time.now - @entry_time) / 3600.0
  end

  def valid?
    duration_hours < 24.0
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.hex(8)}"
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
    size = car_size.to_s.downcase.strip
    rate = RATES[size]
    return 0.0 unless rate

    begin
      duration = Float(duration_hours)
    rescue StandardError
      return 0.0
    end

    return 0.0 if duration.nan? || duration.infinite? || duration < 0
    return 0.0 if duration <= GRACE_PERIOD_HOURS

    billable_hours = (duration - GRACE_PERIOD_HOURS).ceil
    billable_hours = 1 if billable_hours < 1

    total = billable_hours * rate
    max = MAX_FEE[size]
    fee = total > max ? max : total
    fee.to_f
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0, **options)
    small_spots = options.fetch(:small_spots, small_spots)
    medium_spots = options.fetch(:medium_spots, medium_spots)
    large_spots = options.fetch(:large_spots, large_spots)

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    plate_key = plate.to_s
    normalized_size = size.to_s.downcase.strip

    message = @garage.admit_car(plate_key, normalized_size)

    if message.is_a?(String) && message.include?(' is parked at ')
      ticket = ParkingTicket.new(plate_key, normalized_size)
      @active_tickets[plate_key] = ticket
      { success: true, message: message, ticket: ticket }
    else
      { success: false, message: message }
    end
  end

  def exit_car(plate)
    plate_key = plate.to_s
    ticket = @active_tickets[plate_key]
    return { success: false, message: 'No active ticket found' } unless ticket

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(plate_key)
    @active_tickets.delete(plate_key)

    if message.is_a?(String) && message.include?('exited')
      { success: true, message: message, fee: fee, duration_hours: duration }
    else
      { success: false, message: message, fee: fee, duration_hours: duration }
    end
  end

  def garage_status
    small_available = @garage.small
    medium_available = @garage.medium
    large_available = @garage.large
    total_available = small_available + medium_available + large_available
    total_capacity = @garage.total_small + @garage.total_medium + @garage.total_large

    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: total_capacity - total_available,
      total_available: total_available
    }
  end

  def find_ticket(plate)
    @active_tickets[plate.to_s]
  end
end