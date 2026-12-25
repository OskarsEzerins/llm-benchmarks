require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small = small.nil? ? 0 : small.to_i
    @small = 0 if @small < 0
    @medium = medium.nil? ? 0 : medium.to_i
    @medium = 0 if @medium < 0
    @large = large.nil? ? 0 : large.to_i
    @large = 0 if @large < 0

    @parking_spots = {
      small: [],
      medium: [],
      large: []
    }
  end

  def admit_car(license_plate_no, car_size)
    return "No space available" if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    return "No space available" if plate.empty?
    return "No space available" if car_size.nil?

    size = car_size.to_s.downcase.strip
    return "No space available" unless %w[small medium large].include?(size)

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
        "No space available"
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
    end
  end

  def exit_car(license_plate_no)
    return "No car found" if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    return "No car found" if plate.empty?

    [:small, :medium, :large].each do |spot|
      car = @parking_spots[spot].find { |c| c[:plate].to_s == plate }
      if car
        @parking_spots[spot].delete(car)
        case spot
        when :small then @small += 1
        when :medium then @medium += 1
        when :large then @large += 1
        end
        return exit_status(plate)
      end
    end

    "car with license plate no. #{plate} not found"
  end

  def shuffle_medium(kar)
    return "No space available" unless @small > 0

    victim = @parking_spots[:medium].find { |c| c[:size] == 'small' } ||
             @parking_spots[:large].find { |c| c[:size] == 'small' }
    return "No space available" unless victim

    source = @parking_spots[:medium].include?(victim) ? :medium : :large
    @parking_spots[source].delete(victim)
    @parking_spots[:small] << victim
    @small -= 1
    @parking_spots[source] << kar
    parking_status(kar, source.to_s)
  end

  def shuffle_large(kar)
    victim = @parking_spots[:large].find { |c| c[:size] == 'medium' }
    return "No space available" unless victim && @medium > 0

    @parking_spots[:large].delete(victim)
    @parking_spots[:medium] << victim
    @medium -= 1
    @parking_spots[:large] << kar
    parking_status(kar, 'large')
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      "No space available"
    end
  end

  def exit_status(plate = nil)
    plate ? "car with license plate no. #{plate} exited" : "No car found"
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate, :license_plate_no, :plate, :license

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = SecureRandom.uuid
    plate_str = license_plate.nil? ? nil : license_plate.to_s
    @license_plate = plate_str
    @license_plate_no = plate_str
    @plate = plate_str
    @license = plate_str
    @car_size = car_size.nil? ? nil : car_size.to_s.downcase.strip
    @entry_time = entry_time.nil? ? Time.now : entry_time
  end

  def duration_hours
    return 0.0 if @entry_time.nil?
    ((Time.now - @entry_time) / 3600.0).to_f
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
    :small => 2.0,
    :medium => 3.0,
    :large => 5.0
  }

  MAX_FEE = {
    'small' => 20.0,
    'medium' => 30.0,
    'large' => 50.0,
    :small => 20.0,
    :medium => 30.0,
    :large => 50.0
  }

  DAILY_MAXIMUMS = MAX_FEE.dup
  HOURLY_RATES = RATES.dup

  def calculate_fee(car_size, duration_hours)
    return 0.0 if car_size.nil? || duration_hours.nil?

    size = car_size.to_s.downcase.strip
    return 0.0 unless %w[small medium large].include?(size)

    begin
      duration = Float(duration_hours)
    rescue ArgumentError, TypeError
      return 0.0
    end

    return 0.0 if duration < 0
    return 0.0 if duration <= 0.25

    billable_hours = duration.ceil
    rate = RATES[size]
    max_fee = MAX_FEE[size]
    total = billable_hours * rate
    [total, max_fee].min.to_f
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator

  def initialize(*args, **kwargs)
    small = nil
    medium = nil
    large = nil

    if kwargs.any?
      small = kwargs.key?(:small_spots) ? kwargs[:small_spots] : kwargs[:small]
      medium = kwargs.key?(:medium_spots) ? kwargs[:medium_spots] : kwargs[:medium]
      large = kwargs.key?(:large_spots) ? kwargs[:large_spots] : kwargs[:large]
    else
      small, medium, large = args
    end

    @garage = ParkingGarage.new(small || 0, medium || 0, large || 0)
    @fee_calculator = ParkingFeeCalculator.new
    @tickets = {}
    @active_tickets = @tickets
    @tix_in_flight = @tickets
  end

  def admit_car(plate, size)
    return { success: false, message: "No space available" } if plate.nil? || plate.to_s.strip.empty? || size.nil?

    plate_str = plate.to_s.strip
    size_str = size.to_s.downcase.strip
    return { success: false, message: "No space available" } unless %w[small medium large].include?(size_str)

    verdict = @garage.admit_car(plate_str, size_str)

    if verdict.is_a?(String) && verdict.include?('parked')
      ticket = ParkingTicket.new(plate_str, size_str)
      @tickets[plate_str] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict || "No space available" }
    end
  end

  def exit_car(plate)
    return { success: false, message: "No car found" } if plate.nil? || plate.to_s.strip.empty?

    plate_str = plate.to_s.strip
    ticket = @tickets[plate_str]
    return { success: false, message: "car with license plate no. #{plate_str} not found" } unless ticket

    duration = ticket.duration_hours.to_f
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f
    result = @garage.exit_car(plate_str)
    @tickets.delete(plate_str)
    { success: true, message: result, fee: fee, duration_hours: duration }
  end

  def garage_status
    total_available = @garage.small + @garage.medium + @garage.large
    total_occupied = 0
    if @garage.parking_spots
      total_occupied = @garage.parking_spots.values.sum { |arr| arr.is_a?(Array) ? arr.size : 0 }
    end
    {
      small_available: @garage.small,
      medium_available: @garage.medium,
      large_available: @garage.large,
      total_occupied: total_occupied,
      total_available: total_available
    }
  end

  def find_ticket(plate)
    return nil if plate.nil?
    @tickets[plate.to_s.strip]
  end

  def active_tickets
    @tickets
  end

  def tickets
    @tickets
  end
end