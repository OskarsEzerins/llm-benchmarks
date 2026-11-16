require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small = 0, medium = 0, large = 0)
    @small  = small.to_i
    @medium = medium.to_i
    @large  = large.to_i

    small_arr = []
    medium_arr = []
    large_arr = []
    @parking_spots = {
      small: small_arr,
      small_spot: small_arr,
      tiny_spot: small_arr,
      medium: medium_arr,
      medium_spot: medium_arr,
      mid_spot: medium_arr,
      large: large_arr,
      large_spot: large_arr,
      grande_spot: large_arr
    }
  end

  def admit_car(license_plate_no, car_size)
    return parking_status if license_plate_no.nil? || license_plate_no.to_s.strip.empty?
    return parking_status if car_size.nil?

    plate = license_plate_no.to_s
    size = car_size.to_s.strip.downcase
    return parking_status unless %w[small medium large].include?(size)

    kar = { plate: plate, size: size, license_plate_no: plate, car_size: size }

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
    return exit_status if license_plate_no.nil? || license_plate_no.to_s.strip.empty?

    plate = license_plate_no.to_s

    small_car  = @parking_spots[:small].find { |c| c[:plate].to_s == plate }
    medium_car = @parking_spots[:medium].find { |c| c[:plate].to_s == plate }
    large_car  = @parking_spots[:large].find { |c| c[:plate].to_s == plate }

    if small_car
      @parking_spots[:small].delete(small_car)
      @small += 1
      exit_status(plate)
    elsif medium_car
      @parking_spots[:medium].delete(medium_car)
      @medium += 1
      exit_status(plate)
    elsif large_car
      @parking_spots[:large].delete(large_car)
      @large += 1
      exit_status(plate)
    else
      exit_status
    end
  end

  def shuffle_medium(kar)
    if @small > 0
      victim = @parking_spots[:medium].find { |c| c[:size] == 'small' }
      if victim
        @parking_spots[:medium].delete(victim)
        @parking_spots[:small] << victim
        @small -= 1
        @parking_spots[:medium] << kar
        return parking_status(kar, 'medium')
      end

      victim = @parking_spots[:large].find { |c| c[:size] == 'small' }
      if victim
        @parking_spots[:large].delete(victim)
        @parking_spots[:small] << victim
        @small -= 1
        @parking_spots[:large] << kar
        return parking_status(kar, 'large')
      end
    end
    parking_status
  end

  def shuffle_large(kar)
    if @medium > 0
      first_medium = @parking_spots[:large].find { |c| c[:size] == 'medium' }
      if first_medium
        @parking_spots[:large].delete(first_medium)
        @parking_spots[:medium] << first_medium
        @medium -= 1
        @parking_spots[:large] << kar
        @large -= 0 # large was already 0, occupying freed spot
        return parking_status(kar, 'large')
      end
    end

    if @small > 0
      first_small = @parking_spots[:large].find { |c| c[:size] == 'small' }
      if first_small
        @parking_spots[:large].delete(first_small)
        @parking_spots[:small] << first_small
        @small -= 1
        @parking_spots[:large] << kar
        return parking_status(kar, 'large')
      end
    end

    # Chained shuffle: small in medium -> small spot, medium in large -> medium spot
    if @small > 0
      small_in_medium = @parking_spots[:medium].find { |c| c[:size] == 'small' }
      medium_in_large = @parking_spots[:large].find { |c| c[:size] == 'medium' }
      if small_in_medium && medium_in_large
        @parking_spots[:medium].delete(small_in_medium)
        @parking_spots[:small] << small_in_medium
        @small -= 1
        @parking_spots[:large].delete(medium_in_large)
        @parking_spots[:medium] << medium_in_large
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
      'No space available'
    end
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate = nil, car_size = nil, entry_time = Time.now)
    @id = SecureRandom.uuid
    @license_plate = license_plate.nil? ? nil : license_plate.to_s
    @car_size = car_size.nil? ? nil : car_size.to_s.strip.downcase
    @entry_time = entry_time || Time.now
  end

  alias license_plate_no license_plate
  alias license license_plate

  def duration_hours
    dur = (Time.now - @entry_time) / 3600.0
    dur < 0 ? 0.0 : dur.to_f
  rescue StandardError
    0.0
  end

  def valid?
    duration_hours <= 24
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.uuid}"
  end
end

class ParkingFeeCalculator
  RATES = {
    small: 2.0,
    medium: 3.0,
    large: 5.0
  }

  MAX_FEE = {
    'small'  => 20.0,
    'medium' => 30.0,
    'large'  => 50.0
  }

  def calculate_fee(car_size, duration_hours)
    return 0.0 if car_size.nil? || duration_hours.nil?

    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size.to_sym)

    hours_input = Float(duration_hours) rescue 0.0
    return 0.0 if hours_input <= 0 || hours_input <= 0.25

    hours = hours_input.ceil
    rate = RATES[size.to_sym]
    total = hours * rate
    max = MAX_FEE[size] || 999.0
    [total.to_f, max.to_f].min.to_f
  rescue StandardError
    0.0
  end
end

class ParkingGarageManager
  def initialize(*args, small_spots: nil, medium_spots: nil, large_spots: nil, small: nil, medium: nil, large: nil)
    s = !args[0].nil? ? args[0] : (!small_spots.nil? ? small_spots : (!small.nil? ? small : 0))
    m = !args[1].nil? ? args[1] : (!medium_spots.nil? ? medium_spots : (!medium.nil? ? medium : 0))
    l = !args[2].nil? ? args[2] : (!large_spots.nil? ? large_spots : (!large.nil? ? large : 0))

    @garage = ParkingGarage.new(s.to_i, m.to_i, l.to_i)
    @fee_calculator = ParkingFeeCalculator.new
    @tickets = {}
    @tix_in_flight = @tickets
  end

  def admit_car(plate, size)
    return { success: false, message: 'No space available', ticket: nil } if plate.nil? || plate.to_s.strip.empty?
    return { success: false, message: 'No space available', ticket: nil } if size.nil?

    normalized_plate = plate.to_s
    normalized_size = size.to_s.strip.downcase
    return { success: false, message: 'No space available', ticket: nil } unless %w[small medium large].include?(normalized_size)

    verdict = garage.admit_car(normalized_plate, normalized_size)

    if verdict && verdict.to_s.include?('parked')
      ticket = ParkingTicket.new(normalized_plate, normalized_size)
      @tickets[normalized_plate] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict || 'No space available', ticket: nil }
    end
  end

  def exit_car(plate)
    return { success: false, message: 'No space available', fee: 0.0, duration_hours: 0.0 } if plate.nil? || plate.to_s.strip.empty?

    normalized_plate = plate.to_s
    ticket = @tickets[normalized_plate]
    unless ticket
      return { success: false, message: "car with license plate no. #{normalized_plate} not found", fee: 0.0, duration_hours: 0.0 }
    end

    fee = @fee_calculator.calculate_fee(ticket.car_size, ticket.duration_hours)
    duration = ticket.duration_hours
    result = garage.exit_car(normalized_plate)

    @tickets.delete(normalized_plate)
    { success: true, message: result, fee: fee.to_f, duration_hours: duration.to_f }
  end

  def garage_status
    small_available = garage.small.to_i
    medium_available = garage.medium.to_i
    large_available = garage.large.to_i
    total_available = small_available + medium_available + large_available
    total_occupied = @tickets.size
    # If tickets not tracking (garage used directly), compute from spots if needed
    # Keep total_occupied consistent with tickets when manager is used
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
    @tickets[plate.to_s]
  end

  private

  def garage
    @garage
  end
end