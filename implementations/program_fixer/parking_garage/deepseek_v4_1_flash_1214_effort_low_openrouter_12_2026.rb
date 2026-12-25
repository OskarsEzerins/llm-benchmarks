require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small  = small.to_i
    @medium = medium.to_i
    @large  = large.to_i

    @parking_spots = {
      small:  [],
      medium: [],
      large:  []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s
    return "No space available" if plate.strip.empty?

    size = car_size.to_s.downcase
    return "No space available" unless %w[small medium large].include?(size)

    car = { plate: plate, size: size }

    spot = case size
           when 'small'  then try_admit_small(car)
           when 'medium' then try_admit_medium(car)
           when 'large'  then try_admit_large(car)
           end

    spot ? parking_status(car, spot.to_s) : "No space available"
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s

    [:small, :medium, :large].each do |spot|
      car = @parking_spots[spot].find { |c| c[:plate] == plate }
      next unless car

      @parking_spots[spot].delete(car)
      case spot
      when :small  then @small  += 1
      when :medium then @medium += 1
      when :large  then @large  += 1
      end
      return "car with license plate no. #{plate} exited"
    end

    "car with license plate no. #{plate} not found"
  end

  private

  def try_admit_small(car)
    if @small > 0
      @parking_spots[:small] << car
      @small -= 1
      :small
    elsif @medium > 0
      @parking_spots[:medium] << car
      @medium -= 1
      :medium
    elsif @large > 0
      @parking_spots[:large] << car
      @large -= 1
      :large
    end
  end

  def try_admit_medium(car)
    if @medium > 0
      @parking_spots[:medium] << car
      @medium -= 1
      :medium
    elsif @large > 0
      @parking_spots[:large] << car
      @large -= 1
      :large
    elsif shuffle_for_medium(car)
      :medium
    end
  end

  def try_admit_large(car)
    if @large > 0
      @parking_spots[:large] << car
      @large -= 1
      :large
    elsif shuffle_for_large(car)
      :large
    end
  end

  def shuffle_for_medium(car)
    small_in_medium = @parking_spots[:medium].find { |c| c[:size] == 'small' }
    return false unless small_in_medium && @small > 0

    @parking_spots[:medium].delete(small_in_medium)
    @parking_spots[:small] << small_in_medium
    @small -= 1
    @parking_spots[:medium] << car
    true
  end

  def shuffle_for_large(car)
    medium_in_large = @parking_spots[:large].find { |c| c[:size] == 'medium' }
    if medium_in_large && @medium > 0
      @parking_spots[:large].delete(medium_in_large)
      @parking_spots[:medium] << medium_in_large
      @medium -= 1
      @parking_spots[:large] << car
      return true
    end

    small_in_large = @parking_spots[:large].find { |c| c[:size] == 'small' }
    if small_in_large
      if @small > 0
        @parking_spots[:large].delete(small_in_large)
        @parking_spots[:small] << small_in_large
        @small -= 1
        @parking_spots[:large] << car
        return true
      elsif @medium > 0
        @parking_spots[:large].delete(small_in_large)
        @parking_spots[:medium] << small_in_large
        @medium -= 1
        @parking_spots[:large] << car
        return true
      end
    end

    false
  end

  def parking_status(car, space)
    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = generate_ticket_id
    @license_plate = license_plate.to_s
    @car_size      = car_size.to_s.downcase
    @entry_time    = entry_time
  end

  def duration_hours
    return 0.0 unless @entry_time
    (Time.now - @entry_time) / 3600.0
  end

  def valid?
    duration_hours < 24.0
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
  }

  MAX_FEE = {
    'small'  => 20.0,
    'medium' => 30.0,
    'large'  => 50.0
  }

  GRACE_PERIOD = 0.25

  def calculate_fee(car_size, duration_hours)
    return 0.0 if duration_hours.nil?
    return 0.0 unless duration_hours.respond_to?(:to_f)

    dur = duration_hours.to_f
    return 0.0 if dur < 0 || dur <= GRACE_PERIOD

    size = car_size.to_s.downcase
    rate = RATES[size]
    return 0.0 unless rate

    hours = dur.ceil
    total = hours * rate
    [total, MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @tickets        = {}
  end

  def admit_car(plate, size)
    verdict = @garage.admit_car(plate, size)

    if verdict.to_s.include?('parked')
      ticket = ParkingTicket.new(plate, size)
      @tickets[plate.to_s] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict }
    end
  end

  def exit_car(plate)
    key = plate.to_s
    ticket = @tickets[key]
    return { success: false, message: "no active ticket for #{key}" } unless ticket

    fee = @fee_calculator.calculate_fee(ticket.car_size, ticket.duration_hours)
    result = @garage.exit_car(plate)
    @tickets.delete(key)

    { success: true, message: result, fee: fee, duration_hours: ticket.duration_hours }
  end

  def garage_status
    total_available = @garage.small + @garage.medium + @garage.large
    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   @tickets.size,
      total_available:  total_available
    }
  end

  def find_ticket(plate)
    @tickets[plate.to_s]
  end
end