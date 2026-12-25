require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small  = small.to_i
    @medium = medium.to_i
    @large  = large.to_i

    @parking_spots = {
      small: [],
      medium: [],
      large: []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s
    return 'No space available' if plate.strip.empty?

    size = car_size.to_s.downcase
    return 'No space available' unless %w[small medium large].include?(size)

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
        'No space available'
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
    plate = license_plate_no.to_s
    small_car  = @parking_spots[:small].find { |c| c[:plate] == plate }
    medium_car = @parking_spots[:medium].find { |c| c[:plate] == plate }
    large_car  = @parking_spots[:large].find { |c| c[:plate] == plate }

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
      'No such car'
    end
  end

  def shuffle_medium(kar)
    small_in_medium = @parking_spots[:medium].find { |c| c[:size] == 'small' }
    if small_in_medium && @small > 0
      @parking_spots[:medium].delete(small_in_medium)
      @parking_spots[:small] << small_in_medium
      @small -= 1
      @parking_spots[:medium] << kar
      return parking_status(kar, 'medium')
    end

    small_in_large = @parking_spots[:large].find { |c| c[:size] == 'small' }
    if small_in_large && @small > 0
      @parking_spots[:large].delete(small_in_large)
      @parking_spots[:small] << small_in_large
      @small -= 1
      @parking_spots[:large] << kar
      return parking_status(kar, 'large')
    end

    'No space available'
  end

  def shuffle_large(kar)
    medium_in_large = @parking_spots[:large].find { |c| c[:size] == 'medium' }
    if medium_in_large && @medium > 0
      @parking_spots[:large].delete(medium_in_large)
      @parking_spots[:medium] << medium_in_large
      @medium -= 1
      @parking_spots[:large] << kar
      return parking_status(kar, 'large')
    end

    small_in_large = @parking_spots[:large].find { |c| c[:size] == 'small' }
    if small_in_large && @small > 0
      @parking_spots[:large].delete(small_in_large)
      @parking_spots[:small] << small_in_large
      @small -= 1
      @parking_spots[:large] << kar
      return parking_status(kar, 'large')
    end

    small_in_medium = @parking_spots[:medium].find { |c| c[:size] == 'small' }
    if small_in_medium && @small > 0 && medium_in_large
      @parking_spots[:medium].delete(small_in_medium)
      @parking_spots[:small] << small_in_medium
      @small -= 1
      @parking_spots[:large].delete(medium_in_large)
      @parking_spots[:medium] << medium_in_large
      @parking_spots[:large] << kar
      return parking_status(kar, 'large')
    end

    'No space available'
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      'No space available'
    end
  end

  def exit_status(plate = nil)
    if plate
      "car with license plate no. #{plate} exited"
    else
      'No such car'
    end
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  alias_method :license, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s
    @car_size      = car_size.to_s.downcase
    @entry_time    = entry_time
  end

  def duration_hours
    (Time.now - @entry_time) / 3600.0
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
    'small'  => 2.0,
    'medium' => 3.0,
    'large'  => 5.0
  }.freeze

  MAX_FEE = {
    'small'  => 20.0,
    'medium' => 30.0,
    'large'  => 50.0
  }.freeze

  GRACE_PERIOD = 0.25

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.downcase
    rate = RATES[size]
    return 0.0 unless rate

    duration = duration_hours.to_f
    return 0.0 if duration <= GRACE_PERIOD || duration < 0

    billable = duration - GRACE_PERIOD
    hours = billable.ceil
    total = hours * rate
    max = MAX_FEE[size]
    [total, max].min.round(2)
  end
end

class ParkingGarageManager
  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @tickets        = {}
  end

  def admit_car(plate, size)
    result = @garage.admit_car(plate, size)

    if result.start_with?('car with license plate no.')
      ticket = ParkingTicket.new(plate, size)
      @tickets[plate.to_s] = ticket
      { success: true, message: result, ticket: ticket }
    else
      { success: false, message: result }
    end
  end

  def exit_car(plate)
    key = plate.to_s
    ticket = @tickets[key]
    return { success: false, message: 'No such car' } unless ticket

    fee = @fee_calculator.calculate_fee(ticket.car_size, ticket.duration_hours)
    result = @garage.exit_car(plate)

    @tickets.delete(key)
    { success: true, message: result, fee: fee, duration_hours: ticket.duration_hours }
  end

  def garage_status
    available = @garage.small + @garage.medium + @garage.large
    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   @tickets.size,
      total_available:  available
    }
  end

  def find_ticket(plate)
    @tickets[plate.to_s]
  end
end