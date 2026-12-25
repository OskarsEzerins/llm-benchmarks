require 'securerandom'

class ParkingGarage
  class ParkingSpotsHash < Hash
    def initialize
      super()
      self[:small_spot] = []
      self[:medium_spot] = []
      self[:large_spot] = []
    end

    def [](key)
      super(normalize_key(key))
    end

    def []=(key, value)
      super(normalize_key(key), value)
    end

    def fetch(key, *args, &block)
      super(normalize_key(key), *args, &block)
    end

    def key?(key)
      super(normalize_key(key))
    end
    alias include? key?
    alias has_key? key?
    alias member? key?

    def key(value)
      each_pair do |k, v|
        return k if v.equal?(value) || v == value
      end
      nil
    end

    private

    def normalize_key(key)
      case key.to_s.downcase
      when 'small', 'small_spot', 'tiny_spot', 'tiny', 'smallspot'
        :small_spot
      when 'medium', 'medium_spot', 'mid_spot', 'mid', 'mediumspot'
        :medium_spot
      when 'large', 'large_spot', 'grande_spot', 'grande', 'largespot'
        :large_spot
      else
        key
      end
    end
  end

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small_val = nil, medium_val = nil, large_val = nil, **kwargs)
    if small_val.is_a?(Hash)
      h = small_val
      small_val = h[:small] || h[:small_spot] || h[:small_spots] || h['small'] || h['small_spots']
      medium_val = h[:medium] || h[:medium_spot] || h[:medium_spots] || h['medium'] || h['medium_spots']
      large_val = h[:large] || h[:large_spot] || h[:large_spots] || h['large'] || h['large_spots']
    end
    small_val = kwargs[:small] || kwargs[:small_spot] || kwargs[:small_spots] if kwargs.key?(:small) || kwargs.key?(:small_spot) || kwargs.key?(:small_spots)
    medium_val = kwargs[:medium] || kwargs[:medium_spot] || kwargs[:medium_spots] if kwargs.key?(:medium) || kwargs.key?(:medium_spot) || kwargs.key?(:medium_spots)
    large_val = kwargs[:large] || kwargs[:large_spot] || kwargs[:large_spots] if kwargs.key?(:large) || kwargs.key?(:large_spot) || kwargs.key?(:large_spots)

    @small = safe_count(small_val)
    @medium = safe_count(medium_val)
    @large = safe_count(large_val)

    @parking_spots = ParkingSpotsHash.new
  end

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
    @parking_spots.values.flatten.size
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    return parking_status unless plate

    size = normalize_size(car_size)
    return parking_status unless size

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
    else
      parking_status
    end
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return "car with license plate no. #{license_plate_no} not found" unless plate

    small_car = @parking_spots[:small_spot].find { |c| c[:plate] == plate }
    medium_car = @parking_spots[:medium_spot].find { |c| c[:plate] == plate }
    large_car = @parking_spots[:large_spot].find { |c| c[:plate] == plate }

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
      "car with license plate no. #{plate} not found"
    end
  end

  def shuffle_medium(kar)
    plate = kar[:plate] || kar[:license_plate_no] || kar['plate']
    size = kar[:size] || kar[:car_size] || kar['size'] || 'medium'
    car = { plate: plate.to_s, size: size.to_s.downcase }
    return parking_status unless plate && !plate.to_s.strip.empty?

    if @small > 0
      victim = @parking_spots[:medium_spot].find { |c| c[:size] == 'small' }
      if victim
        @parking_spots[:medium_spot].delete(victim)
        @parking_spots[:small_spot] << victim
        @small -= 1
        @medium += 1
        @parking_spots[:medium_spot] << car
        @medium -= 1
        return parking_status(car, 'medium')
      end

      victim_large = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
      if victim_large
        @parking_spots[:large_spot].delete(victim_large)
        @parking_spots[:small_spot] << victim_large
        @small -= 1
        @large += 1
        @parking_spots[:large_spot] << car
        @large -= 1
        return parking_status(car, 'large')
      end
    end

    parking_status
  end

  def shuffle_large(kar)
    plate = kar[:plate] || kar[:license_plate_no] || kar['plate']
    size = kar[:size] || kar[:car_size] || kar['size'] || 'large'
    car = { plate: plate.to_s, size: size.to_s.downcase }
    return parking_status unless plate && !plate.to_s.strip.empty?

    # Direct: medium car in large spot -> medium spot
    if @medium > 0
      victim = @parking_spots[:large_spot].find { |c| c[:size] == 'medium' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:medium_spot] << victim
        @medium -= 1
        @large += 1
        @parking_spots[:large_spot] << car
        @large -= 1
        return parking_status(car, 'large')
      end
    end

    # Direct: small car in large spot -> small spot (preferred) or medium spot
    if @small > 0
      victim = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:small_spot] << victim
        @small -= 1
        @large += 1
        @parking_spots[:large_spot] << car
        @large -= 1
        return parking_status(car, 'large')
      end
    end

    if @medium > 0
      victim = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:medium_spot] << victim
        @medium -= 1
        @large += 1
        @parking_spots[:large_spot] << car
        @large -= 1
        return parking_status(car, 'large')
      end
    end

    # Cascade: medium car in large, small car in medium, small spot free
    if @small > 0
      medium_victim = @parking_spots[:large_spot].find { |c| c[:size] == 'medium' }
      small_victim = @parking_spots[:medium_spot].find { |c| c[:size] == 'small' }
      if medium_victim && small_victim
        @parking_spots[:medium_spot].delete(small_victim)
        @parking_spots[:small_spot] << small_victim
        @small -= 1
        @medium += 1

        @parking_spots[:large_spot].delete(medium_victim)
        @parking_spots[:medium_spot] << medium_victim
        @medium -= 1
        @large += 1

        @parking_spots[:large_spot] << car
        @large -= 1
        return parking_status(car, 'large')
      end
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    if car && space
      plate = car[:plate] || car[:license_plate_no] || car['plate']
      "car with license plate no. #{plate} is parked at #{space}"
    else
      'No space available'
    end
  end

  def exit_status(plate = nil)
    plate ? "car with license plate no. #{plate} exited" : 'car with license plate no.  not found'
  end

  private

  def safe_count(value)
    count = value.to_i
    count = 0 if count < 0
    count
  rescue StandardError
    0
  end

  def normalize_plate(plate)
    return nil if plate.nil?
    str = plate.to_s.strip
    return nil if str.empty?
    str
  rescue StandardError
    nil
  end

  def normalize_size(size)
    return nil if size.nil?
    str = size.to_s.strip.downcase
    return nil unless %w[small medium large].include?(str)
    str
  rescue StandardError
    nil
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate = nil, car_size = nil, entry_time = nil, **kwargs)
    if license_plate.is_a?(Hash)
      h = license_plate
      license_plate = h[:license_plate] || h[:license_plate_no] || h[:plate] || h['license_plate'] || h['license_plate_no']
      car_size = h[:car_size] || h[:size] || h['car_size'] || h['size']
      entry_time = h[:entry_time] || h['entry_time']
    end
    license_plate = kwargs[:license_plate] || kwargs[:license_plate_no] || kwargs[:plate] if kwargs.key?(:license_plate) || kwargs.key?(:license_plate_no) || kwargs.key?(:plate)
    car_size = kwargs[:car_size] || kwargs[:size] if kwargs.key?(:car_size) || kwargs.key?(:size)
    entry_time = kwargs[:entry_time] if kwargs.key?(:entry_time)

    @id = generate_ticket_id
    @license_plate = license_plate.nil? ? ''.to_s : license_plate.to_s.strip
    @car_size = car_size.nil? ? ''.to_s : car_size.to_s.strip.downcase
    @entry_time = normalize_entry_time(entry_time)
  end

  def license_plate_no
    @license_plate
  end
  alias plate license_plate
  alias license license_plate

  def duration_hours
    entry = @entry_time
    return 0.0 unless entry
    ((Time.now - entry) / 3600.0).to_f
  rescue StandardError
    0.0
  end

  def valid?
    duration_hours <= 24.0
  end

  def expired?
    !valid?
  end

  private

  def generate_ticket_id
    SecureRandom.uuid
  end

  def normalize_entry_time(value)
    return Time.now if value.nil?
    return value if value.is_a?(Time)
    return Time.at(value) if value.is_a?(Numeric)
    Time.now
  rescue StandardError
    Time.now
  end
end

class ParkingFeeCalculator
  RATES = {
    'small' => 2.0,
    'medium' => 3.0,
    'large' => 5.0
  }

  MAX_FEE = {
    'small' => 20.0,
    'medium' => 30.0,
    'large' => 50.0
  }

  def calculate_fee(car_size, duration_hours)
    size = car_size.nil? ? '' : car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)

    duration = begin
      Float(duration_hours)
    rescue StandardError, TypeError
      0.0
    end

    return 0.0 if duration.nil? || duration <= 0
    return 0.0 if duration.nan? rescue false
    return MAX_FEE[size].to_f if duration.infinite? rescue false
    return 0.0 if duration <= 0.25

    hours = (duration - 0.25).ceil
    hours = 1 if hours < 1
    rate = RATES[size].to_f
    total = hours * rate
    max_fee = (MAX_FEE[size] || total).to_f
    [total, max_fee].min.to_f
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(*args, **kwargs)
    @garage = ParkingGarage.new(*args, **kwargs)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
    @tix_in_flight = @active_tickets
  end

  def admit_car(plate, size)
    normalized_plate = plate.nil? ? nil : plate.to_s.strip
    normalized_plate = nil if normalized_plate && normalized_plate.empty?
    normalized_size = size.nil? ? nil : size.to_s.strip.downcase

    verdict = @garage.admit_car(plate, size)

    if verdict.to_s.include?('parked')
      ticket_plate = normalized_plate || plate.to_s
      ticket = ParkingTicket.new(ticket_plate, normalized_size)
      @active_tickets[ticket_plate] = ticket
      { success: true, message: verdict.to_s, ticket: ticket }
    else
      { success: false, message: verdict.to_s.include?('No space') ? 'No space available' : verdict.to_s, ticket: nil }
    end
  end

  def exit_car(plate)
    return { success: false, message: 'car with license plate no.  not found', fee: 0.0, duration_hours: 0.0 } if plate.nil? || plate.to_s.strip.empty?

    normalized_plate = plate.to_s.strip
    ticket = @active_tickets[normalized_plate]

    if ticket
      duration = ticket.duration_hours.to_f
      fee = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f
      result = @garage.exit_car(normalized_plate)
      @active_tickets.delete(normalized_plate)
      message = result.to_s.include?('exited') ? result.to_s : "car with license plate no. #{normalized_plate} exited"
      { success: true, message: message, fee: fee, duration_hours: duration }
    else
      result = @garage.exit_car(normalized_plate)
      if result.to_s.include?('exited')
        { success: true, message: result.to_s, fee: 0.0, duration_hours: 0.0 }
      else
        { success: false, message: result.to_s, fee: 0.0, duration_hours: 0.0 }
      end
    end
  end

  def garage_status
    occupied = @garage.parking_spots.values.flatten.size
    # Fall back to active tickets if spots somehow empty but tickets exist
    occupied = @active_tickets.size if occupied == 0 && @active_tickets.size > 0
    {
      small_available: @garage.small,
      medium_available: @garage.medium,
      large_available: @garage.large,
      total_occupied: occupied,
      total_available: @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(plate)
    return nil if plate.nil?
    @active_tickets[plate.to_s.strip]
  end
  alias get_ticket find_ticket

  def tickets
    @active_tickets
  end
end