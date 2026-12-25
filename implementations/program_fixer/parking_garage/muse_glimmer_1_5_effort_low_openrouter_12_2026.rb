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
    return parking_status unless valid_plate?(license_plate_no) && valid_size?(car_size)

    plate = license_plate_no.to_s
    size = car_size.to_s.downcase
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
    return exit_status unless valid_plate?(license_plate_no)

    plate = license_plate_no.to_s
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
      exit_status
    end
  end

  private

  def valid_plate?(plate)
    !plate.nil? && !plate.to_s.strip.empty?
  end

  def valid_size?(size)
    !size.nil? && %w[small medium large].include?(size.to_s.downcase.strip)
  end

  def shuffle_medium(kar)
    # Move a small car out of medium/large into a free small spot
    if @small > 0
      %i[medium large].each do |where|
        victim = @parking_spots[where].find { |c| c[:size] == 'small' }
        next unless victim
        @parking_spots[where].delete(victim)
        @parking_spots[:small] << victim
        @small -= 1
        if where == :medium
          @medium -= 1
          @parking_spots[:medium] << kar
          return parking_status(kar, 'medium')
        else
          @large -= 1
          @parking_spots[:large] << kar
          return parking_status(kar, 'large')
        end
      end
    end
    parking_status
  end

  def shuffle_large(kar)
    if @medium > 0
      victim = @parking_spots[:large].find { |c| c[:size] == 'medium' }
      if victim
        @parking_spots[:large].delete(victim)
        @parking_spots[:medium] << victim
        @medium -= 1
        @parking_spots[:large] << kar
        @large -= 1
        return parking_status(kar, 'large')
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
    plate ? "car with license plate no. #{plate} exited" : "No space available"
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate, :license_plate_no

  def initialize(license_plate, car_size, entry_time = Time.now)
    @license_plate = license_plate.nil? ? nil : license_plate.to_s
    @license_plate_no = @license_plate
    @car_size = car_size.nil? ? nil : car_size.to_s.downcase.strip
    @entry_time = entry_time.is_a?(Time) ? entry_time : Time.now
    @id = generate_ticket_id
  end

  def duration_hours
    ((Time.now - @entry_time) / 3600.0).to_f
  rescue StandardError
    0.0
  end

  def valid?
    duration_hours <= 24.0
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.hex(4).upcase}-#{SecureRandom.random_number(1000..9999)}"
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
    return 0.0 if car_size.nil? || duration_hours.nil?
    size = car_size.to_s.downcase.strip
    return 0.0 unless RATES.key?(size)
    begin
      duration = Float(duration_hours)
    rescue StandardError
      return 0.0
    end
    return 0.0 if duration < 0
    return 0.0 if duration <= 0.25
    hours = duration.ceil
    total = hours * RATES[size]
    [total.to_f, MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  def initialize(small_spots = nil, medium_spots = nil, large_spots = nil, **kwargs)
    small_spots = kwargs[:small_spots] || kwargs[:small] if small_spots.nil?
    medium_spots = kwargs[:medium_spots] || kwargs[:medium] if medium_spots.nil?
    large_spots = kwargs[:large_spots] || kwargs[:large] if large_spots.nil?
    small_spots ||= 0
    medium_spots ||= 0
    large_spots ||= 0
    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @tix_in_flight = {}
    @tickets = @tix_in_flight
  end

  def admit_car(plate, size)
    return { success: false, message: "No space available" } if plate.nil? || plate.to_s.strip.empty? || size.nil? || !%w[small medium large].include?(size.to_s.downcase.strip)

    plate_str = plate.to_s
    size_str = size.to_s.downcase.strip
    verdict = @garage.admit_car(plate_str, size_str)

    if verdict.to_s.include?('parked')
      ticket = ParkingTicket.new(plate_str, size_str)
      @tix_in_flight[plate_str] = ticket
      { success: true, message: verdict, ticket: ticket }
    else
      { success: false, message: verdict }
    end
  end

  def exit_car(plate)
    return { success: false, message: "No space available" } if plate.nil? || plate.to_s.strip.empty?
    plate_str = plate.to_s
    ticket = @tix_in_flight[plate_str]
    return { success: false, message: "No space available" } unless ticket

    duration = ticket.duration_hours.to_f
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f
    result = @garage.exit_car(plate_str)
    @tix_in_flight.delete(plate_str)
    { success: true, message: result, fee: fee, duration_hours: duration }
  end

  def garage_status
    total_occupied = @tix_in_flight.size
    total_available = @garage.small + @garage.medium + @garage.large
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
    @tix_in_flight[plate.to_s]
  end

  private

  def garage
    @garage
  end
end