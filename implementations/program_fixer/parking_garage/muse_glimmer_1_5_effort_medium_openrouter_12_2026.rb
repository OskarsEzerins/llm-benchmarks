require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small = 0, medium = 0, large = 0)
    @small = small.to_i
    @medium = medium.to_i
    @large = large.to_i
    @small = 0 if @small.negative?
    @medium = 0 if @medium.negative?
    @large = 0 if @large.negative?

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

    size = car_size.to_s.strip.downcase
    return "No space available" unless %w[small medium large].include?(size)

    kar = { plate: plate, size: size }

    case size
    when 'small'
      if @small.positive?
        @parking_spots[:small] << kar
        @small -= 1
        parking_status(kar, 'small')
      elsif @medium.positive?
        @parking_spots[:medium] << kar
        @medium -= 1
        parking_status(kar, 'medium')
      elsif @large.positive?
        @parking_spots[:large] << kar
        @large -= 1
        parking_status(kar, 'large')
      else
        "No space available"
      end
    when 'medium'
      if @medium.positive?
        @parking_spots[:medium] << kar
        @medium -= 1
        parking_status(kar, 'medium')
      elsif @large.positive?
        @parking_spots[:large] << kar
        @large -= 1
        parking_status(kar, 'large')
      else
        shuffle_medium(kar) || "No space available"
      end
    when 'large'
      if @large.positive?
        @parking_spots[:large] << kar
        @large -= 1
        parking_status(kar, 'large')
      else
        shuffle_large(kar) || "No space available"
      end
    else
      "No space available"
    end
  end

  def exit_car(license_plate_no)
    return "No car found" if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    return "No car found" if plate.empty?

    if (car = @parking_spots[:small].find { |c| c[:plate] == plate })
      @parking_spots[:small].delete(car)
      @small += 1
      exit_status(plate)
    elsif (car = @parking_spots[:medium].find { |c| c[:plate] == plate })
      @parking_spots[:medium].delete(car)
      @medium += 1
      exit_status(plate)
    elsif (car = @parking_spots[:large].find { |c| c[:plate] == plate })
      @parking_spots[:large].delete(car)
      @large += 1
      exit_status(plate)
    else
      "No car found"
    end
  end

  private

  def shuffle_medium(kar)
    # A small car in a medium spot can move to a free small spot.
    if @small.positive?
      if (victim = @parking_spots[:medium].find { |c| c[:size] == 'small' })
        @parking_spots[:medium].delete(victim)
        @parking_spots[:small] << victim
        @small -= 1
        @parking_spots[:medium] << kar
        @medium -= 1
        return parking_status(kar, 'medium')
      end
      if (victim = @parking_spots[:large].find { |c| c[:size] == 'small' })
        @parking_spots[:large].delete(victim)
        @parking_spots[:small] << victim
        @small -= 1
        @parking_spots[:large] << kar
        @large -= 1
        return parking_status(kar, 'large')
      end
    end
    nil
  end

  def shuffle_large(kar)
    # A medium car in a large spot can move to a free medium spot.
    if @medium.positive?
      if (victim = @parking_spots[:large].find { |c| c[:size] == 'medium' })
        @parking_spots[:large].delete(victim)
        @parking_spots[:medium] << victim
        @medium -= 1
        @parking_spots[:large] << kar
        @large -= 1
        return parking_status(kar, 'large')
      end
    end
    # A small car in a large spot can move to a free small or medium spot.
    if @small.positive?
      if (victim = @parking_spots[:large].find { |c| c[:size] == 'small' })
        @parking_spots[:large].delete(victim)
        @parking_spots[:small] << victim
        @small -= 1
        @parking_spots[:large] << kar
        @large -= 1
        return parking_status(kar, 'large')
      end
    elsif @medium.positive?
      if (victim = @parking_spots[:large].find { |c| c[:size] == 'small' })
        @parking_spots[:large].delete(victim)
        @parking_spots[:medium] << victim
        @medium -= 1
        @parking_spots[:large] << kar
        @large -= 1
        return parking_status(kar, 'large')
      end
    end
    nil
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
  attr_reader :id, :entry_time, :car_size, :license_plate, :license_plate_no

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = license_plate.nil? ? '' : license_plate.to_s
    @license_plate_no = @license_plate
    @car_size = car_size.nil? ? '' : car_size.to_s.strip.downcase
    @entry_time = entry_time || Time.now
  end

  def duration_hours
    return 0.0 unless @entry_time

    ((Time.now - @entry_time) / 3600.0).to_f
  end

  def valid?
    duration_hours <= 24.0
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.uuid}"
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

  def calculate_fee(car_size, duration_hours)
    return 0.0 if car_size.nil? || duration_hours.nil?

    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)

    begin
      duration = Float(duration_hours)
    rescue ArgumentError, TypeError
      return 0.0
    end
    return 0.0 if duration.negative?
    return 0.0 if duration <= 0.25

    hours = duration.ceil
    total = hours * RATES[size]
    [total, MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  def initialize(small = nil, medium = nil, large = nil, small_spots: nil, medium_spots: nil, large_spots: nil)
    small = small_spots unless small_spots.nil?
    medium = medium_spots unless medium_spots.nil?
    large = large_spots unless large_spots.nil?
    small = 0 if small.nil?
    medium = 0 if medium.nil?
    large = 0 if large.nil?

    @garage = ParkingGarage.new(small, medium, large)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
    @tickets = @active_tickets
    @tix_in_flight = @active_tickets
  end

  def admit_car(plate, size)
    return { success: false, message: "No space available" } if plate.nil?

    plate_str = plate.to_s.strip
    return { success: false, message: "No space available" } if plate_str.empty?
    return { success: false, message: "No space available" } if size.nil?

    normalized_size = size.to_s.strip.downcase
    return { success: false, message: "No space available" } unless %w[small medium large].include?(normalized_size)

    verdict = @garage.admit_car(plate_str, normalized_size)

    if verdict.is_a?(String) && verdict.include?('is parked at')
      ticket = ParkingTicket.new(plate_str, normalized_size)
      @active_tickets[plate_str] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: "No space available" }
    end
  end

  def exit_car(plate)
    return { success: false, message: "No ticket found" } if plate.nil?

    plate_str = plate.to_s.strip
    return { success: false, message: "No ticket found" } if plate_str.empty?

    ticket = @active_tickets[plate_str]
    return { success: false, message: "No ticket found" } unless ticket

    duration = ticket.duration_hours.to_f
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f
    result = @garage.exit_car(plate_str)
    @active_tickets.delete(plate_str)
    { success: true, message: result, fee: fee, duration_hours: duration }
  end

  def garage_status
    small_available = @garage.small
    medium_available = @garage.medium
    large_available = @garage.large
    total_available = small_available + medium_available + large_available
    total_occupied = @active_tickets.size
    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: total_occupied,
      total_available: total_available
    }
  end

  def find_ticket(plate)
    return nil if plate.nil?

    @active_tickets[plate.to_s.strip]
  end

  def active_tickets
    @active_tickets.dup
  end

  private

  def garage
    @garage
  end
end