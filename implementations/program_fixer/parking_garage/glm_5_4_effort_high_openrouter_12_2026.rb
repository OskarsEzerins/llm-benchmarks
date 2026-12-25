require 'securerandom'

class ParkingGarage
  VALID_SIZES = ['small', 'medium', 'large'].freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small  = small.to_i
    @medium = medium.to_i
    @large  = large.to_i

    @parking_spots = {
      tiny_spot:   [],
      mid_spot:    [],
      grande_spot: []
    }
  end

  def admit_car(license_plate_no, car_size)
    return parking_status if license_plate_no.nil?
    plate = license_plate_no.to_s
    return parking_status if plate.strip.empty?

    size = car_size.nil? ? nil : car_size.to_s.downcase.strip
    return parking_status unless VALID_SIZES.include?(size)

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small > 0
        @parking_spots[:tiny_spot] << car
        @small -= 1
        parking_status(car, 'small')
      elsif @medium > 0
        @parking_spots[:mid_spot] << car
        @medium -= 1
        parking_status(car, 'medium')
      elsif @large > 0
        @parking_spots[:grande_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        parking_status
      end

    when 'medium'
      if @medium > 0
        @parking_spots[:mid_spot] << car
        @medium -= 1
        parking_status(car, 'medium')
      elsif @large > 0
        @parking_spots[:grande_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        shuffle_medium(car)
      end

    when 'large'
      if @large > 0
        @parking_spots[:grande_spot] << car
        @large -= 1
        parking_status(car, 'large')
      else
        shuffle_large(car)
      end
    end
  end

  def exit_car(license_plate_no)
    return exit_status if license_plate_no.nil?
    plate = license_plate_no.to_s

    found = nil
    spot_key = nil

    @parking_spots.each do |key, cars|
      found = cars.find { |c| c[:plate] == plate }
      if found
        spot_key = key
        break
      end
    end

    return exit_status unless found

    @parking_spots[spot_key].delete(found)

    case spot_key
    when :tiny_spot   then @small  += 1
    when :mid_spot    then @medium += 1
    when :grande_spot then @large  += 1
    end

    exit_status(plate)
  end

  def shuffle_medium(car)
    # A medium car needs a medium or large spot; try to relocate a small car
    # parked in a medium spot into a small spot.
    if @small > 0
      victim = @parking_spots[:mid_spot].find { |c| c[:size] == 'small' }
      if victim
        @parking_spots[:mid_spot].delete(victim)
        @parking_spots[:tiny_spot] << victim
        @small -= 1
        @parking_spots[:mid_spot] << car
        @medium -= 1
        return parking_status(car, 'medium')
      end
    end

    # Otherwise try to relocate a small car parked in a large spot.
    if @small > 0
      victim = @parking_spots[:grande_spot].find { |c| c[:size] == 'small' }
      if victim
        @parking_spots[:grande_spot].delete(victim)
        @parking_spots[:tiny_spot] << victim
        @small -= 1
        @parking_spots[:grande_spot] << car
        @large -= 1
        return parking_status(car, 'large')
      end
    end

    parking_status
  end

  def shuffle_large(car)
    # A large car needs a large spot; relocate a small or medium car
    # parked in a large spot into a smaller spot if possible.
    if @small > 0
      victim = @parking_spots[:grande_spot].find { |c| c[:size] == 'small' }
      if victim
        @parking_spots[:grande_spot].delete(victim)
        @parking_spots[:tiny_spot] << victim
        @small -= 1
        @parking_spots[:grande_spot] << car
        @large -= 1
        return parking_status(car, 'large')
      end
    end

    if @medium > 0
      victim = @parking_spots[:grande_spot].find { |c| c[:size] == 'medium' }
      if victim
        @parking_spots[:grande_spot].delete(victim)
        @parking_spots[:mid_spot] << victim
        @medium -= 1
        @parking_spots[:grande_spot] << car
        @large -= 1
        return parking_status(car, 'large')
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
    if plate
      "car with license plate no. #{plate} exited"
    else
      'No car found'
    end
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s
    @car_size      = car_size.to_s.downcase.strip
    @entry_time    = entry_time
  end

  def duration_hours
    (Time.now - entry_time) / 3600.0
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
    size = car_size.nil? ? nil : car_size.to_s.downcase.strip
    return 0.0 unless RATES.key?(size)

    duration = begin
      Float(duration_hours)
    rescue ArgumentError, TypeError
      return 0.0
    end

    return 0.0 if duration.nan? || duration < 0
    return 0.0 if duration <= GRACE_PERIOD

    hours = duration.ceil
    total = hours * RATES[size]
    [total, MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage          = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator  = ParkingFeeCalculator.new
    @tickets_in_flight = {}
    @capacities = {
      small:  small_spots.to_i,
      medium: medium_spots.to_i,
      large:  large_spots.to_i
    }
  end

  def admit_car(plate, size)
    if plate.nil? || plate.to_s.strip.empty?
      return { success: false, message: 'No space available' }
    end

    normalized_size = size.nil? ? nil : size.to_s.downcase.strip
    unless ['small', 'medium', 'large'].include?(normalized_size)
      return { success: false, message: 'No space available' }
    end

    plate_str = plate.to_s
    verdict = @garage.admit_car(plate_str, normalized_size)

    if verdict.include?('parked')
      ticket = ParkingTicket.new(plate_str, normalized_size)
      @tickets_in_flight[plate_str] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict }
    end
  end

  def exit_car(plate)
    return { success: false, message: 'No car found' } if plate.nil?

    plate_str = plate.to_s
    ticket = @tickets_in_flight[plate_str]

    if ticket
      fee = @fee_calculator.calculate_fee(ticket.car_size, ticket.duration_hours)
      duration = ticket.duration_hours
      result = @garage.exit_car(plate_str)
      @tickets_in_flight.delete(plate_str)
      { success: true, message: result, fee: fee, duration_hours: duration }
    else
      result = @garage.exit_car(plate_str)
      if result.include?('exited')
        { success: true, message: result, fee: 0.0, duration_hours: 0.0 }
      else
        { success: false, message: 'No car found' }
      end
    end
  end

  def garage_status
    small_available     = @garage.small
    medium_available    = @garage.medium
    large_available     = @garage.large
    total_capacity      = @capacities[:small] + @capacities[:medium] + @capacities[:large]
    total_available     = small_available + medium_available + large_available
    total_occupied      = total_capacity - total_available

    {
      small_available:  small_available,
      medium_available: medium_available,
      large_available:  large_available,
      total_occupied:   total_occupied,
      total_available:  total_available
    }
  end

  def find_ticket(plate)
    return nil if plate.nil?
    @tickets_in_flight[plate.to_s]
  end
end