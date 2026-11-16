require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  VALID_SIZES = ['small', 'medium', 'large'].freeze

  def initialize(small, medium, large)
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
    return "Invalid license plate" if license_plate_no.nil?
    plate = license_plate_no.to_s.strip
    return "Invalid license plate" if plate.empty?

    return "Invalid car size" if car_size.nil?
    size = car_size.to_s.strip.downcase
    return "Invalid car size" unless VALID_SIZES.include?(size)

    return "Car with license plate no. #{plate} is already parked" if car_parked?(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small > 0
        @parking_spots[:small_spot] << car
        @small -= 1
        parking_status(car, 'small')
      elsif @medium > 0
        @parking_spots[:medium_spot] << car
        @medium -= 1
        parking_status(car, 'medium')
      elsif @large > 0
        @parking_spots[:large_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        parking_status
      end

    when 'medium'
      if @medium > 0
        @parking_spots[:medium_spot] << car
        @medium -= 1
        parking_status(car, 'medium')
      elsif @large > 0
        @parking_spots[:large_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        shuffle_medium(car)
      end

    when 'large'
      if @large > 0
        @parking_spots[:large_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        shuffle_large(car)
      end
    end
  end

  def exit_car(license_plate_no)
    return exit_status if license_plate_no.nil?
    plate = license_plate_no.to_s.strip
    return exit_status if plate.empty?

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

  def shuffle_medium(car)
    return parking_status unless @small > 0

    small_in_medium = @parking_spots[:medium_spot].find { |c| c[:size] == 'small' }
    if small_in_medium
      @parking_spots[:medium_spot].delete(small_in_medium)
      @parking_spots[:small_spot] << small_in_medium
      @small -= 1
      @parking_spots[:medium_spot] << car
      return parking_status(car, 'medium')
    end

    small_in_large = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
    if small_in_large
      @parking_spots[:large_spot].delete(small_in_large)
      @parking_spots[:small_spot] << small_in_large
      @small -= 1
      @parking_spots[:large_spot] << car
      return parking_status(car, 'large')
    end

    parking_status
  end

  def shuffle_large(car)
    if @medium > 0
      movable = @parking_spots[:large_spot].find { |c| c[:size] == 'medium' || c[:size] == 'small' }
      if movable
        @parking_spots[:large_spot].delete(movable)
        @parking_spots[:medium_spot] << movable
        @medium -= 1
        @parking_spots[:large_spot] << car
        return parking_status(car, 'large')
      end
    end

    if @small > 0
      small_in_large = @parking_spots[:large_spot].find { |c| c[:size] == 'small' }
      if small_in_large
        @parking_spots[:large_spot].delete(small_in_large)
        @parking_spots[:small_spot] << small_in_large
        @small -= 1
        @parking_spots[:large_spot] << car
        return parking_status(car, 'large')
      end

      medium_in_large = @parking_spots[:large_spot].find { |c| c[:size] == 'medium' }
      small_in_medium = @parking_spots[:medium_spot].find { |c| c[:size] == 'small' }
      if medium_in_large && small_in_medium
        @parking_spots[:medium_spot].delete(small_in_medium)
        @parking_spots[:small_spot] << small_in_medium
        @small -= 1

        @parking_spots[:large_spot].delete(medium_in_large)
        @parking_spots[:medium_spot] << medium_in_large

        @parking_spots[:large_spot] << car
        return parking_status(car, 'large')
      end
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    if car && space
      "car with license plate no. #{car[:plate]} is parked at #{space}"
    else
      "No space available"
    end
  end

  def exit_status(plate = nil)
    if plate
      "car with license plate no. #{plate} exited"
    else
      "Car not found"
    end
  end

  def total_occupied
    @parking_spots.values.flatten.size
  end

  def total_available
    @small + @medium + @large
  end

  private

  def car_parked?(plate)
    @parking_spots.values.flatten.any? { |c| c[:plate] == plate }
  end
end

class ParkingTicket
  attr_reader :id, :ticket_id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @ticket_id     = @id
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time.is_a?(Time) ? entry_time : Time.now
  end

  def duration_hours
    ((Time.now - @entry_time) / 3600.0).round(2)
  end

  def valid?
    duration_hours <= 24.0
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.hex(4).upcase}"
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
    return 0.0 if car_size.nil? || duration_hours.nil?
    return 0.0 unless duration_hours.is_a?(Numeric)
    return 0.0 if duration_hours <= 0

    size = car_size.to_s.strip.downcase
    rate = RATES[size]
    return 0.0 unless rate

    return 0.0 if duration_hours <= GRACE_PERIOD

    billable_hours = duration_hours.ceil
    total = (billable_hours * rate).to_f
    [total, MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots, medium_spots, large_spots)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    if plate.nil? || plate.to_s.strip.empty?
      return { success: false, message: "Invalid license plate", ticket: nil }
    end

    if size.nil? || !ParkingGarage::VALID_SIZES.include?(size.to_s.strip.downcase)
      return { success: false, message: "Invalid car size", ticket: nil }
    end

    clean_plate = plate.to_s.strip
    clean_size  = size.to_s.strip.downcase

    if @active_tickets.key?(clean_plate)
      return { success: false, message: "Car with license plate no. #{clean_plate} is already parked", ticket: nil }
    end

    verdict = @garage.admit_car(clean_plate, clean_size)

    if verdict.include?('is parked at')
      ticket = ParkingTicket.new(clean_plate, clean_size)
      @active_tickets[clean_plate] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict, ticket: nil }
    end
  end

  def exit_car(plate)
    if plate.nil? || plate.to_s.strip.empty?
      return { success: false, message: "Invalid license plate", fee: 0.0, duration_hours: 0.0 }
    end

    clean_plate = plate.to_s.strip
    ticket = @active_tickets[clean_plate]

    unless ticket
      return { success: false, message: "Car not found", fee: 0.0, duration_hours: 0.0 }
    end

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result   = @garage.exit_car(clean_plate)

    @active_tickets.delete(clean_plate)
    {
      success:        true,
      message:        result,
      fee:            fee,
      duration_hours: duration,
      ticket:         ticket
    }
  end

  def garage_status
    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   @active_tickets.size,
      total_available:  @garage.total_available,
      active_tickets:   @active_tickets.size
    }
  end

  def find_ticket(plate)
    return nil if plate.nil?
    @active_tickets[plate.to_s.strip]
  end
end