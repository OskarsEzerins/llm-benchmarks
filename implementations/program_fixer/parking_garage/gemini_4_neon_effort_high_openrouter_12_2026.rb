require 'securerandom'

class ParkingGarage
  VALID_SIZES = %w[small medium large].freeze

  attr_reader :parking_spots, :small, :medium, :large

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
    return 'Invalid license plate' if license_plate_no.nil? || license_plate_no.to_s.strip.empty?

    plate = license_plate_no.to_s.strip
    size  = car_size.to_s.strip.downcase
    return 'Invalid car size' unless VALID_SIZES.include?(size)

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
    return exit_status if license_plate_no.nil? || license_plate_no.to_s.strip.empty?

    plate = license_plate_no.to_s.strip

    if (idx = @parking_spots[:small_spot].index { |c| c[:plate] == plate })
      @parking_spots[:small_spot].delete_at(idx)
      @small += 1
      exit_status(plate)
    elsif (idx = @parking_spots[:medium_spot].index { |c| c[:plate] == plate })
      @parking_spots[:medium_spot].delete_at(idx)
      @medium += 1
      exit_status(plate)
    elsif (idx = @parking_spots[:large_spot].index { |c| c[:plate] == plate })
      @parking_spots[:large_spot].delete_at(idx)
      @large += 1
      exit_status(plate)
    else
      exit_status
    end
  end

  def shuffle_medium(car)
    return parking_status unless @small > 0

    if (idx = @parking_spots[:medium_spot].index { |c| c[:size] == 'small' })
      small_car = @parking_spots[:medium_spot].delete_at(idx)
      @parking_spots[:small_spot] << small_car
      @small -= 1
      @parking_spots[:medium_spot] << car
      return parking_status(car, 'medium')
    end

    if (idx = @parking_spots[:large_spot].index { |c| c[:size] == 'small' })
      small_car = @parking_spots[:large_spot].delete_at(idx)
      @parking_spots[:small_spot] << small_car
      @small -= 1
      @parking_spots[:large_spot] << car
      return parking_status(car, 'large')
    end

    parking_status
  end

  def shuffle_large(car)
    small_idx = @parking_spots[:large_spot].index { |c| c[:size] == 'small' }
    if small_idx && @small > 0
      small_car = @parking_spots[:large_spot].delete_at(small_idx)
      @parking_spots[:small_spot] << small_car
      @small -= 1
      @parking_spots[:large_spot] << car
      return parking_status(car, 'large')
    end

    medium_idx = @parking_spots[:large_spot].index { |c| c[:size] == 'medium' }
    if medium_idx && @medium > 0
      medium_car = @parking_spots[:large_spot].delete_at(medium_idx)
      @parking_spots[:medium_spot] << medium_car
      @medium -= 1
      @parking_spots[:large_spot] << car
      return parking_status(car, 'large')
    end

    if small_idx && @medium > 0
      small_car = @parking_spots[:large_spot].delete_at(small_idx)
      @parking_spots[:medium_spot] << small_car
      @medium -= 1
      @parking_spots[:large_spot] << car
      return parking_status(car, 'large')
    end

    if medium_idx && @small > 0
      small_in_med_idx = @parking_spots[:medium_spot].index { |c| c[:size] == 'small' }
      if small_in_med_idx
        small_car  = @parking_spots[:medium_spot].delete_at(small_in_med_idx)
        medium_car = @parking_spots[:large_spot].delete_at(medium_idx)
        @parking_spots[:small_spot] << small_car
        @small -= 1
        @parking_spots[:medium_spot] << medium_car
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
      'No space available'
    end
  end

  def exit_status(plate = nil)
    if plate
      "car with license plate no. #{plate} exited"
    else
      'Car not found'
    end
  end
end

class ParkingTicket
  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time || Time.now
  end

  def duration_hours
    [(Time.now - @entry_time) / 3600.0, 0.0].max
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
  GRACE_PERIOD_HOURS = 0.25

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

  def calculate_fee(car_size, duration_hours)
    return 0.0 if car_size.nil? || duration_hours.nil?

    size = car_size.to_s.strip.downcase
    rate = RATES[size]
    return 0.0 unless rate

    duration = Float(duration_hours)
    return 0.0 if duration.nan? || duration.infinite? || duration <= GRACE_PERIOD_HOURS

    hours = duration.ceil
    total = hours * rate
    [total, MAX_FEE[size]].min.to_f
  rescue ArgumentError, TypeError
    0.0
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
    verdict = @garage.admit_car(plate, size)

    if verdict.is_a?(String) && verdict.include?('parked')
      normalized_plate = plate.to_s.strip
      normalized_size  = size.to_s.strip.downcase
      ticket = ParkingTicket.new(normalized_plate, normalized_size)
      @active_tickets[normalized_plate] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict }
    end
  end

  def exit_car(plate)
    return { success: false, message: 'Car not found' } if plate.nil? || plate.to_s.strip.empty?

    normalized_plate = plate.to_s.strip
    ticket = @active_tickets[normalized_plate]
    return { success: false, message: 'Car not found' } unless ticket

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result   = @garage.exit_car(normalized_plate)

    @active_tickets.delete(normalized_plate)
    { success: true, message: result, fee: fee, duration_hours: duration }
  end

  def garage_status
    small_available  = @garage.small
    medium_available = @garage.medium
    large_available  = @garage.large
    total_occupied   = @garage.parking_spots.values.sum(&:size)

    {
      small_available:  small_available,
      medium_available: medium_available,
      large_available:  large_available,
      total_occupied:   total_occupied,
      total_available:  small_available + medium_available + large_available
    }
  end

  def find_ticket(plate)
    return nil if plate.nil? || plate.to_s.strip.empty?

    @active_tickets[plate.to_s.strip]
  end
end