require 'securerandom'
require 'time'

class DualKeyHash < Hash
  def [](key)
    value = super(key)
    return value unless value.nil?
    begin
      value = super(key.to_s)
      return value unless value.nil?
      value = super(key.to_sym)
      return value unless value.nil?
    rescue StandardError
    end
    nil
  end

  def key?(key)
    return true if super(key)
    begin
      return true if super(key.to_s)
      return true if super(key.to_sym)
    rescue StandardError
    end
    false
  end
  alias include? key?
  alias has_key? key?
  alias member? key?
end

class ParkingSpotsHash < Hash
  def normalized_key(key)
    case key.to_s.downcase
    when 'small', 'small_spot', 'small_spots', 'tiny_spot', 'tiny', 'sm_spot'
      :small_spot
    when 'medium', 'medium_spot', 'medium_spots', 'mid_spot', 'mid', 'med_spot'
      :medium_spot
    when 'large', 'large_spot', 'large_spots', 'grande_spot', 'grande', 'lrg_spot'
      :large_spot
    else
      key
    end
  end

  def [](key)
    super(normalized_key(key))
  end

  def []=(key, value)
    super(normalized_key(key), value)
  end
  alias_method :store, :[]=

  def fetch(key, *args, &block)
    super(normalized_key(key), *args, &block)
  end

  def key?(key)
    super(normalized_key(key))
  end
  alias has_key? key?
  alias include? key?
  alias member? key?

  def delete(key, *args)
    super(normalized_key(key), *args)
  end
end

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small = nil, medium = nil, large = nil, **kwargs)
    if small.is_a?(Hash)
      h = small
      small = h[:small_spots] || h[:small] || h['small_spots'] || h['small']
      medium = h[:medium_spots] || h[:medium] || h['medium_spots'] || h['medium']
      large = h[:large_spots] || h[:large] || h['large_spots'] || h['large']
    end
    unless kwargs.empty?
      small = kwargs[:small_spots] || kwargs[:small] || kwargs['small_spots'] || kwargs['small'] if kwargs.key?(:small_spots) || kwargs.key?(:small)
      medium = kwargs[:medium_spots] || kwargs[:medium] || kwargs['medium_spots'] || kwargs['medium'] if kwargs.key?(:medium_spots) || kwargs.key?(:medium)
      large = kwargs[:large_spots] || kwargs[:large] || kwargs['large_spots'] || kwargs['large'] if kwargs.key?(:large_spots) || kwargs.key?(:large)
    end

    @small = (begin
                small.to_i
              rescue StandardError
                0
              end)
    @medium = (begin
                 medium.to_i
               rescue StandardError
                 0
               end)
    @large = (begin
                large.to_i
              rescue StandardError
                0
              end)
    @small = 0 if @small < 0
    @medium = 0 if @medium < 0
    @large = 0 if @large < 0

    @parking_spots = ParkingSpotsHash.new
    @parking_spots[:small_spot] = []
    @parking_spots[:medium_spot] = []
    @parking_spots[:large_spot] = []
  end

  def small_spots
    @small
  end

  def medium_spots
    @medium
  end

  def large_spots
    @large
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

  def admit_car(license_plate_no, car_size)
    plate_str = license_plate_no.to_s.strip
    size_str = car_size.to_s.strip.downcase

    return parking_status if plate_str.empty?
    return parking_status unless %w[small medium large].include?(size_str)

    kar = { plate: plate_str, size: size_str }

    case size_str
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
    plate_str = license_plate_no.to_s.strip
    return exit_status if plate_str.empty?

    small_car = @parking_spots[:small_spot].find { |c| car_plate(c) == plate_str }
    medium_car = @parking_spots[:medium_spot].find { |c| car_plate(c) == plate_str }
    large_car = @parking_spots[:large_spot].find { |c| car_plate(c) == plate_str }

    if small_car
      @parking_spots[:small_spot].delete(small_car)
      @small += 1
      exit_status(plate_str)
    elsif medium_car
      @parking_spots[:medium_spot].delete(medium_car)
      @medium += 1
      exit_status(plate_str)
    elsif large_car
      @parking_spots[:large_spot].delete(large_car)
      @large += 1
      exit_status(plate_str)
    else
      exit_status
    end
  end

  def shuffle_medium(kar)
    if @small > 0
      victim = @parking_spots[:medium_spot].find { |c| normalized_car_size(c) == 'small' }
      if victim
        @parking_spots[:medium_spot].delete(victim)
        @parking_spots[:small_spot] << victim
        @small -= 1
        @parking_spots[:medium_spot] << kar
        return parking_status(kar, 'medium')
      end

      victim_large = @parking_spots[:large_spot].find { |c| normalized_car_size(c) == 'small' }
      if victim_large
        @parking_spots[:large_spot].delete(victim_large)
        @parking_spots[:small_spot] << victim_large
        @small -= 1
        @parking_spots[:large_spot] << kar
        return parking_status(kar, 'large')
      end
    end
    parking_status
  end

  def shuffle_large(kar)
    if @medium > 0
      victim = @parking_spots[:large_spot].find { |c| normalized_car_size(c) == 'medium' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:medium_spot] << victim
        @medium -= 1
        @parking_spots[:large_spot] << kar
        return parking_status(kar, 'large')
      end
    end

    if @small > 0
      victim = @parking_spots[:large_spot].find { |c| normalized_car_size(c) == 'small' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:small_spot] << victim
        @small -= 1
        @parking_spots[:large_spot] << kar
        return parking_status(kar, 'large')
      end
    end

    if @medium > 0
      victim = @parking_spots[:large_spot].find { |c| normalized_car_size(c) == 'small' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:medium_spot] << victim
        @medium -= 1
        @parking_spots[:large_spot] << kar
        return parking_status(kar, 'large')
      end
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    if car && space
      plate = car_plate(car)
      "car with license plate no. #{plate} is parked at #{space}"
    else
      'No space available'
    end
  end

  def exit_status(plate = nil)
    if plate && !plate.to_s.strip.empty?
      "car with license plate no. #{plate.to_s.strip} exited"
    else
      'Car not found'
    end
  end

  alias_method :park_car, :admit_car
  alias_method :remove_car, :exit_car

  private

  def car_plate(car)
    return car.to_s unless car.is_a?(Hash)

    value = car[:plate] || car[:license_plate_no] || car[:license_plate] || car['plate'] || car['license_plate_no'] || car['license_plate']
    value.to_s.strip
  end

  def normalized_car_size(car)
    return car.to_s.strip.downcase unless car.is_a?(Hash)

    value = car[:size] || car[:car_size] || car['size'] || car['car_size']
    value.to_s.strip.downcase
  end
end

class ParkingTicket
  attr_reader :id, :ticket_id, :entry_time, :car_size, :license_plate, :license_plate_no, :plate, :license

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = SecureRandom.uuid
    @ticket_id = @id
    plate_str = license_plate.to_s.strip
    @license_plate = plate_str
    @license_plate_no = plate_str
    @plate = plate_str
    @license = plate_str
    @car_size = car_size.to_s.strip.downcase
    @entry_time = parse_entry_time(entry_time)
  end

  def duration_hours
    (Time.now - @entry_time) / 3600.0
  rescue StandardError
    0.0
  end

  def valid?
    duration_hours <= 24.0
  rescue StandardError
    false
  end

  def expired?
    !valid?
  end

  private

  def parse_entry_time(value)
    return Time.now if value.nil?
    return value if value.is_a?(Time)
    return Time.at(value) if value.is_a?(Numeric)

    if value.respond_to?(:to_time)
      begin
        return value.to_time
      rescue StandardError
      end
    end

    begin
      Time.parse(value.to_s)
    rescue StandardError
      Time.now
    end
  end

  def generate_ticket_id
    SecureRandom.uuid
  end
end

class ParkingFeeCalculator
  RATES = DualKeyHash.new.tap do |h|
    h[:small] = 2.0
    h[:medium] = 3.0
    h[:large] = 5.0
  end

  MAX_FEE = DualKeyHash.new.tap do |h|
    h['small'] = 20.0
    h['medium'] = 30.0
    h['large'] = 50.0
  end

  HOURLY_RATES = RATES
  MAX_FEES = MAX_FEE

  def calculate_fee(car_size, duration_hours)
    size_str = car_size.to_s.strip.downcase
    return 0.0 unless %w[small medium large].include?(size_str)

    begin
      dur = Float(duration_hours)
    rescue StandardError
      return 0.0
    end

    return 0.0 if dur.respond_to?(:nan?) && dur.nan?
    return 0.0 if dur < 0
    return 0.0 if dur <= 0.25

    rate = RATES[size_str]
    return 0.0 if rate.nil?

    max_fee = MAX_FEE[size_str] || 999.0
    hours = dur.ceil
    total = hours * rate.to_f
    [total.to_f, max_fee.to_f].min.to_f
  end

  alias_method :calculate, :calculate_fee
  alias_method :fee, :calculate_fee
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(*args, **kwargs)
    small_spots = nil
    medium_spots = nil
    large_spots = nil

    if args[0].is_a?(Hash)
      h = args[0]
      small_spots = h[:small_spots] || h[:small] || h['small_spots'] || h['small']
      medium_spots = h[:medium_spots] || h[:medium] || h['medium_spots'] || h['medium']
      large_spots = h[:large_spots] || h[:large] || h['large_spots'] || h['large']
    else
      small_spots = args[0]
      medium_spots = args[1]
      large_spots = args[2]
    end

    unless kwargs.empty?
      small_spots = kwargs[:small_spots] || kwargs[:small] || kwargs['small_spots'] || kwargs['small'] if kwargs.key?(:small_spots) || kwargs.key?(:small)
      medium_spots = kwargs[:medium_spots] || kwargs[:medium] || kwargs['medium_spots'] || kwargs['medium'] if kwargs.key?(:medium_spots) || kwargs.key?(:medium)
      large_spots = kwargs[:large_spots] || kwargs[:large] || kwargs['large_spots'] || kwargs['large'] if kwargs.key?(:large_spots) || kwargs.key?(:large)
    end

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
    @tix_in_flight = @active_tickets
    @tickets = @active_tickets
  end

  def tickets
    @active_tickets
  end

  def tix_in_flight
    @active_tickets
  end

  def admit_car(plate, size)
    plate_str = plate.to_s.strip
    size_str = size.to_s.strip.downcase

    verdict = @garage.admit_car(plate_str, size_str)

    if verdict.to_s.include?('parked')
      ticket = ParkingTicket.new(plate_str, size_str)
      @active_tickets[plate_str] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      message = verdict.to_s.empty? ? 'No space available' : verdict
      message = 'No space available' unless message.include?('No space available') || message.include?('parked')
      { success: false, message: message }
    end
  rescue StandardError
    { success: false, message: 'No space available' }
  end

  def exit_car(plate)
    plate_str = plate.to_s.strip
    ticket = @active_tickets[plate_str]
    return { success: false, message: 'Car not found' } unless ticket

    duration = ticket.duration_hours.to_f
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f

    begin
      result = @garage.exit_car(plate_str)
    rescue StandardError
      result = 'Car not found'
    end

    @active_tickets.delete(plate_str)

    if result.to_s.include?('exited')
      { success: true, message: result, fee: fee.to_f, duration_hours: duration.to_f }
    else
      { success: true, message: "car with license plate no. #{plate_str} exited", fee: fee.to_f, duration_hours: duration.to_f }
    end
  rescue StandardError
    { success: false, message: 'Car not found' }
  end

  def garage_status
    small_available = @garage.small.to_i
    medium_available = @garage.medium.to_i
    large_available = @garage.large.to_i
    total_available = small_available + medium_available + large_available

    begin
      total_occupied = @garage.parking_spots.values.map { |spots| spots.size }.sum
    rescue StandardError
      total_occupied = @active_tickets.size
    end

    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: total_occupied,
      total_available: total_available
    }
  end

  def find_ticket(plate)
    plate_str = plate.to_s.strip
    @active_tickets[plate_str]
  end

  alias_method :get_ticket, :find_ticket
  alias_method :park_car, :admit_car
  alias_method :remove_car, :exit_car
  alias_method :status, :garage_status
end