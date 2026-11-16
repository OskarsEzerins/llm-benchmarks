require 'securerandom'

class ParkingSpotsHash < Hash
  ALIASES = {
    tiny_spot: :small,
    small_spot: :small,
    mid_spot: :medium,
    medium_spot: :medium,
    grande_spot: :large,
    large_spot: :large
  }.freeze

  def [](key)
    k = normalize_key(key)
    super(k)
  end

  def []=(key, value)
    k = normalize_key(key)
    super(k, value)
  end

  def fetch(key, *args, &block)
    k = normalize_key(key)
    super(k, *args, &block)
  end

  private

  def normalize_key(key)
    if key.is_a?(String) || key.is_a?(Symbol)
      sym = key.to_sym
      ALIASES[sym] || sym
    else
      key
    end
  rescue StandardError
    key
  end
end

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large
  attr_reader :capacity

  def initialize(*args, **kwargs)
    @small = (kwargs[:small] || kwargs[:small_spots] || kwargs[:small_spot] || args[0] || 0).to_i
    @medium = (kwargs[:medium] || kwargs[:medium_spots] || kwargs[:medium_spot] || args[1] || 0).to_i
    @large = (kwargs[:large] || kwargs[:large_spots] || kwargs[:large_spot] || args[2] || 0).to_i
    @small = 0 if @small < 0
    @medium = 0 if @medium < 0
    @large = 0 if @large < 0

    @parking_spots = ParkingSpotsHash.new
    @parking_spots[:small] = []
    @parking_spots[:medium] = []
    @parking_spots[:large] = []

    @capacity = @small + @medium + @large
  end

  def admit_car(license_plate_no, car_size)
    return parking_status if license_plate_no.nil? || car_size.nil?

    plate = license_plate_no.to_s.strip
    return parking_status if plate.empty?

    size = car_size.to_s.strip.downcase
    return parking_status unless %w[small medium large].include?(size)

    kar = { plate: plate, size: size }

    case size
    when 'small'
      if @small > 0
        @parking_spots[:small] << kar
        @small -= 1
        parking_status(kar, 'small')
      elsif @medium > 0
        @parking_spots[:medium] << kar
        @medium -= 1
        parking_status(kar, 'medium')
      elsif @large > 0
        @parking_spots[:large] << kar
        @large -= 1
        parking_status(kar, 'large')
      else
        parking_status
      end
    when 'medium'
      if @medium > 0
        @parking_spots[:medium] << kar
        @medium -= 1
        parking_status(kar, 'medium')
      elsif @large > 0
        @parking_spots[:large] << kar
        @large -= 1
        parking_status(kar, 'large')
      else
        shuffle_medium(kar)
      end
    when 'large'
      if @large > 0
        @parking_spots[:large] << kar
        @large -= 1
        parking_status(kar, 'large')
      else
        shuffle_large(kar)
      end
    else
      parking_status
    end
  end

  def exit_car(license_plate_no)
    return exit_status if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    return exit_status if plate.empty?

    small_car = @parking_spots[:small].find { |c| c[:plate].to_s == plate }
    if small_car
      @parking_spots[:small].delete(small_car)
      @small += 1
      return exit_status(plate)
    end

    medium_car = @parking_spots[:medium].find { |c| c[:plate].to_s == plate }
    if medium_car
      @parking_spots[:medium].delete(medium_car)
      @medium += 1
      return exit_status(plate)
    end

    large_car = @parking_spots[:large].find { |c| c[:plate].to_s == plate }
    if large_car
      @parking_spots[:large].delete(large_car)
      @large += 1
      return exit_status(plate)
    end

    exit_status
  end

  def shuffle_medium(kar)
    # Try to move a small car from medium/large to a smaller available spot
    if @small > 0
      %i[medium large].each do |spot|
        victim = @parking_spots[spot].find { |c| c[:size] == 'small' }
        next unless victim

        @parking_spots[spot].delete(victim)
        @parking_spots[:small] << victim
        @small -= 1
        @parking_spots[spot] << kar
        return parking_status(kar, spot.to_s)
      end
    end

    # Try moving a small car from large to medium if medium somehow available
    # (handled by direct allocation normally, kept for completeness)
    parking_status
  end

  def shuffle_large(kar)
    victim = @parking_spots[:large].find { |c| %w[medium small].include?(c[:size]) }
    if victim
      destination = nil
      if victim[:size] == 'small' && @small > 0
        destination = :small
      elsif @medium > 0
        destination = :medium
      elsif victim[:size] == 'small' && @small > 0
        destination = :small
      end

      if destination
        @parking_spots[:large].delete(victim)
        @parking_spots[destination] << victim
        if destination == :small
          @small -= 1
        else
          @medium -= 1
        end
        @parking_spots[:large] << kar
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
    if plate && !plate.to_s.strip.empty?
      "car with license plate no. #{plate} exited"
    else
      'car not found'
    end
  end

  # Convenience aliases
  def small_available
    @small
  end

  def medium_available
    @medium
  end

  def large_available
    @large
  end

  def total_available
    @small + @medium + @large
  end

  def total_occupied
    capacity - total_available
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = SecureRandom.uuid
    @license_plate = license_plate.nil? ? nil : license_plate.to_s
    @car_size = car_size.nil? ? nil : car_size.to_s.strip.downcase
    @entry_time = entry_time || Time.now
  end

  alias_method :license_plate_no, :license_plate
  alias_method :license, :license_plate
  alias_method :plate, :license_plate

  def duration_hours
    ((Time.now - @entry_time) / 3600.0).to_f
  rescue StandardError
    0.0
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
    'large' => 5.0,
    small: 2.0,
    medium: 3.0,
    large: 5.0
  }.freeze

  MAX_FEE = {
    'small' => 20.0,
    'medium' => 30.0,
    'large' => 50.0,
    small: 20.0,
    medium: 30.0,
    large: 50.0
  }.freeze

  HOURLY_RATES = {
    'small' => 2.0,
    'medium' => 3.0,
    'large' => 5.0
  }.freeze

  DAILY_MAX = {
    'small' => 20.0,
    'medium' => 30.0,
    'large' => 50.0
  }.freeze

  GRACE_PERIOD = 0.25

  def calculate_fee(car_size, duration_hours)
    return 0.0 if car_size.nil? || duration_hours.nil?

    size = car_size.to_s.strip.downcase
    return 0.0 unless %w[small medium large].include?(size)

    duration = begin
      Float(duration_hours)
    rescue StandardError
      return 0.0
    end

    return 0.0 if duration <= 0
    return 0.0 if duration <= GRACE_PERIOD

    hours = duration.ceil
    rate = HOURLY_RATES[size]
    total = hours * rate
    max_fee = DAILY_MAX[size]
    fee = [total, max_fee].min
    fee.to_f
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(*args, **kwargs)
    small_spots = kwargs[:small_spots] || kwargs[:small_spot] || kwargs[:small] || args[0] || 0
    medium_spots = kwargs[:medium_spots] || kwargs[:medium_spot] || kwargs[:medium] || args[1] || 0
    large_spots = kwargs[:large_spots] || kwargs[:large_spot] || kwargs[:large] || args[2] || 0

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
    @tix_in_flight = @active_tickets
    @tickets = @active_tickets
    @total_spots = @garage.capacity
  end

  def admit_car(plate, size)
    return { success: false, message: 'No space available', ok: false, msg: 'No space available', ticket: nil, tix: nil } if plate.nil? || size.nil?

    plate_str = plate.to_s.strip
    if plate_str.empty?
      return { success: false, message: 'No space available', ok: false, msg: 'No space available', ticket: nil, tix: nil }
    end

    size_str = size.to_s.strip.downcase
    unless %w[small medium large].include?(size_str)
      return { success: false, message: 'No space available', ok: false, msg: 'No space available', ticket: nil, tix: nil }
    end

    verdict = @garage.admit_car(plate_str, size_str)

    if verdict.to_s.include?('parked')
      ticket = ParkingTicket.new(plate_str, size_str)
      @active_tickets[plate_str] = ticket
      { success: true, message: verdict, ok: true, msg: verdict, ticket: ticket, tix: ticket }
    else
      { success: false, message: verdict, ok: false, msg: verdict, ticket: nil, tix: nil }
    end
  rescue StandardError => e
    { success: false, message: 'No space available', ok: false, msg: 'No space available', ticket: nil, tix: nil }
  end

  def exit_car(plate)
    return { success: false, message: 'Ticket not found', ok: false, msg: 'Ticket not found', fee: 0.0, duration_hours: 0.0, hours: 0.0 } if plate.nil?

    plate_str = plate.to_s.strip
    return { success: false, message: 'Ticket not found', ok: false, msg: 'Ticket not found', fee: 0.0, duration_hours: 0.0, hours: 0.0 } if plate_str.empty?

    ticket = @active_tickets[plate_str]
    unless ticket
      # Try garage exit directly if no ticket but car present
      result = @garage.exit_car(plate_str)
      if result.to_s.include?('exited')
        return { success: true, message: result, ok: true, msg: result, fee: 0.0, duration_hours: 0.0, hours: 0.0 }
      else
        return { success: false, message: result, ok: false, msg: result, fee: 0.0, duration_hours: 0.0, hours: 0.0 }
      end
    end

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result = @garage.exit_car(plate_str)
    @active_tickets.delete(plate_str)

    { success: true, message: result, ok: true, msg: result, fee: fee.to_f, duration_hours: duration.to_f, hours: duration.to_f }
  rescue StandardError
    { success: false, message: 'Ticket not found', ok: false, msg: 'Ticket not found', fee: 0.0, duration_hours: 0.0, hours: 0.0 }
  end

  def garage_status
    small_available = @garage.small.to_i
    medium_available = @garage.medium.to_i
    large_available = @garage.large.to_i
    total_available = small_available + medium_available + large_available
    total_occupied = @total_spots - total_available
    total_occupied = 0 if total_occupied < 0

    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: total_occupied,
      total_available: total_available,
      small_open: small_available,
      med_open: medium_available,
      lrg_open: large_available,
      spots_left: total_available,
      ticking: @active_tickets.size
    }
  end

  def find_ticket(plate)
    return nil if plate.nil?

    @active_tickets[plate.to_s.strip] || @active_tickets[plate]
  end

  alias_method :tickets, :active_tickets
end