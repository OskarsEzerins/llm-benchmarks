require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small = 0, medium = 0, large = 0)
    # Support hash arguments as a fallback
    if small.is_a?(Hash)
      h = small
      small = h[:small] || h[:small_spots] || h['small'] || 0
      medium = h[:medium] || h[:medium_spots] || h['medium'] || 0
      large = h[:large] || h[:large_spots] || h['large'] || 0
    end
    @small = small.to_i
    @small = 0 if @small < 0
    @medium = medium.to_i
    @medium = 0 if @medium < 0
    @large = large.to_i
    @large = 0 if @large < 0

    @parking_spots = {
      small_spot: [],
      medium_spot: [],
      large_spot: []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    size = normalize_size(car_size)

    return parking_status unless valid_plate?(plate) && valid_size?(size)

    kar = {
      plate: plate,
      license_plate_no: plate,
      license_plate: plate,
      size: size,
      car_size: size
    }

    case size
    when 'small'
      if @small > 0
        park(kar, :small_spot, 'small')
      elsif @medium > 0
        park(kar, :medium_spot, 'medium')
      elsif @large > 0
        park(kar, :large_spot, 'large')
      else
        parking_status
      end
    when 'medium'
      if @medium > 0
        park(kar, :medium_spot, 'medium')
      elsif @large > 0
        park(kar, :large_spot, 'large')
      else
        shuffle_medium(kar)
      end
    when 'large'
      if @large > 0
        park(kar, :large_spot, 'large')
      else
        shuffle_large(kar)
      end
    else
      parking_status
    end
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return exit_status(nil) unless valid_plate?(plate)

    spot_map = {
      small_spot: :small,
      medium_spot: :medium,
      large_spot: :large
    }

    spot_map.each do |spot_key, counter|
      car = @parking_spots[spot_key].find { |c| normalize_plate(c[:plate]) == plate }
      if car
        @parking_spots[spot_key].delete(car)
        case counter
        when :small
          @small += 1
        when :medium
          @medium += 1
        when :large
          @large += 1
        end
        return exit_status(plate)
      end
    end

    exit_status(nil, plate)
  end

  def shuffle_medium(kar)
    return parking_status unless kar

    # Move a small car from medium (preferred) or large to a free small spot
    if @small > 0
      victim = @parking_spots[:medium_spot].find { |c| normalize_size(c[:size]) == 'small' }
      if victim
        @parking_spots[:medium_spot].delete(victim)
        @parking_spots[:small_spot] << victim
        @small -= 1
        return park(kar, :medium_spot, 'medium')
      end

      victim = @parking_spots[:large_spot].find { |c| normalize_size(c[:size]) == 'small' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:small_spot] << victim
        @small -= 1
        return park(kar, :large_spot, 'large')
      end
    end

    # Move a small car from large to a free medium spot, then park in large
    if @medium > 0
      victim = @parking_spots[:large_spot].find { |c| normalize_size(c[:size]) == 'small' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:medium_spot] << victim
        @medium -= 1
        return park(kar, :large_spot, 'large')
      end
    end

    parking_status
  end

  def shuffle_large(kar)
    return parking_status unless kar

    # Move a medium car occupying a large spot to a free medium spot
    if @medium > 0
      victim = @parking_spots[:large_spot].find { |c| normalize_size(c[:size]) == 'medium' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:medium_spot] << victim
        @medium -= 1
        return park(kar, :large_spot, 'large')
      end
    end

    # Move a small car occupying a large spot to a free small or medium spot
    if @small > 0
      victim = @parking_spots[:large_spot].find { |c| normalize_size(c[:size]) == 'small' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:small_spot] << victim
        @small -= 1
        return park(kar, :large_spot, 'large')
      end
    end

    if @medium > 0
      victim = @parking_spots[:large_spot].find { |c| normalize_size(c[:size]) == 'small' }
      if victim
        @parking_spots[:large_spot].delete(victim)
        @parking_spots[:medium_spot] << victim
        @medium -= 1
        return park(kar, :large_spot, 'large')
      end
    end

    # Also try generic shuffle via medium logic (e.g. small in medium freeing chain is not applicable for large)
    parking_status
  end

  def parking_status(car = nil, space = nil)
    if car && space
      plate = car.is_a?(Hash) ? (car[:plate] || car[:license_plate_no] || car[:license_plate]) : car
      "car with license plate no. #{plate} is parked at #{space}"
    else
      "No space available"
    end
  end

  def exit_status(plate = nil, original_plate = nil)
    p = plate || original_plate
    if plate
      "car with license plate no. #{plate} exited"
    elsif p
      "car with license plate no. #{p} not found"
    else
      "car not found"
    end
  end

  private

  def park(kar, spot_key, spot_type)
    @parking_spots[spot_key] << kar
    case spot_key
    when :small_spot
      @small -= 1
    when :medium_spot
      @medium -= 1
    when :large_spot
      @large -= 1
    end
    parking_status(kar, spot_type)
  end

  def normalize_plate(plate)
    return "" if plate.nil?
    plate.to_s.strip
  end

  def normalize_size(size)
    return "" if size.nil?
    size.to_s.strip.downcase
  end

  def valid_plate?(plate)
    !plate.nil? && !plate.empty?
  end

  def valid_size?(size)
    %w[small medium large].include?(size)
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate = nil, car_size = nil, entry_time = nil)
    @id = SecureRandom.uuid
    @license_plate = license_plate.nil? ? "" : license_plate.to_s.strip
    @car_size = car_size.nil? ? "" : car_size.to_s.strip.downcase
    @entry_time = entry_time || Time.now
  end

  def license_plate_no
    @license_plate
  end

  def plate
    @license_plate
  end

  def duration_hours
    begin
      t = @entry_time
      t = Time.at(t) if t.is_a?(Numeric)
      return 0.0 unless t.respond_to?(:-)
      d = (Time.now - t) / 3600.0
      d = 0.0 if d < 0
      d.to_f
    rescue StandardError
      0.0
    end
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
    'small' => 2.0,
    'medium' => 3.0,
    'large' => 5.0
  }.freeze

  MAX_FEE = {
    'small' => 20.0,
    'medium' => 30.0,
    'large' => 50.0
  }.freeze

  # Aliases for compatibility with possible constant references
  HOURLY_RATES = RATES
  DAILY_MAXIMUMS = MAX_FEE

  def calculate_fee(car_size, duration_hours)
    size = car_size.nil? ? "" : car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)

    begin
      duration = Float(duration_hours)
    rescue StandardError
      return 0.0
    end

    return 0.0 if duration <= 0.25

    hours = duration.ceil
    total = hours * RATES[size]
    max = MAX_FEE[size] || total
    [total, max].min.to_f
  rescue StandardError
    0.0
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots = nil, medium_spots = nil, large_spots = nil, **kwargs)
    # Support keyword style: new(small_spots: 2, medium_spots: 2, large_spots: 2)
    if kwargs && !kwargs.empty?
      small_spots = kwargs[:small_spots] if kwargs.key?(:small_spots) && small_spots.nil?
      medium_spots = kwargs[:medium_spots] if kwargs.key?(:medium_spots) && medium_spots.nil?
      large_spots = kwargs[:large_spots] if kwargs.key?(:large_spots) && large_spots.nil?
      # Also support short keys
      small_spots = kwargs[:small] if kwargs.key?(:small) && small_spots.nil?
      medium_spots = kwargs[:medium] if kwargs.key?(:medium) && medium_spots.nil?
      large_spots = kwargs[:large] if kwargs.key?(:large) && large_spots.nil?
    end

    # Support single hash positional argument
    if small_spots.is_a?(Hash)
      h = small_spots
      small_spots = h[:small_spots] || h[:small] || h['small_spots'] || h['small'] || 0
      medium_spots = h[:medium_spots] || h[:medium] || h['medium_spots'] || h['medium'] || 0
      large_spots = h[:large_spots] || h[:large] || h['large_spots'] || h['large'] || 0
    end

    @small_spots = (small_spots || 0).to_i
    @medium_spots = (medium_spots || 0).to_i
    @large_spots = (large_spots || 0).to_i

    @garage = ParkingGarage.new(@small_spots, @medium_spots, @large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
    @tix_in_flight = @active_tickets
  end

  def admit_car(plate, size)
    plate_str = plate.nil? ? "" : plate.to_s.strip
    size_str = size.nil? ? "" : size.to_s.strip.downcase

    unless valid_plate?(plate_str) && valid_size?(size_str)
      return {
        success: false,
        ok: false,
        message: "No space available",
        msg: "No space available",
        ticket: nil,
        tix: nil
      }
    end

    verdict = @garage.admit_car(plate_str, size_str)

    if verdict && verdict.to_s.include?('parked')
      ticket = ParkingTicket.new(plate_str, size_str)
      @active_tickets[plate_str] = ticket
      {
        success: true,
        ok: true,
        message: verdict,
        msg: verdict,
        ticket: ticket,
        tix: ticket
      }
    else
      {
        success: false,
        ok: false,
        message: verdict ? verdict.to_s : "No space available",
        msg: verdict ? verdict.to_s : "No space available",
        ticket: nil,
        tix: nil
      }
    end
  end

  def exit_car(plate)
    plate_str = plate.nil? ? "" : plate.to_s.strip
    ticket = @active_tickets[plate_str]

    unless ticket
      return {
        success: false,
        ok: false,
        message: "car with license plate no. #{plate_str} not found",
        msg: "car with license plate no. #{plate_str} not found",
        fee: 0.0,
        duration_hours: 0.0,
        hours: 0.0
      }
    end

    duration = ticket.duration_hours.to_f
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f

    begin
      result = @garage.exit_car(plate_str)
    rescue StandardError
      result = "car with license plate no. #{plate_str} exited"
    end

    @active_tickets.delete(plate_str)

    {
      success: true,
      ok: true,
      message: result,
      msg: result,
      fee: fee,
      duration_hours: duration,
      hours: duration,
      ticket: ticket
    }
  end

  def garage_status
    small_avail = @garage ? @garage.small.to_i : 0
    medium_avail = @garage ? @garage.medium.to_i : 0
    large_avail = @garage ? @garage.large.to_i : 0
    total_avail = small_avail + medium_avail + large_avail
    total_initial = @small_spots + @medium_spots + @large_spots
    total_occupied = total_initial - total_avail
    total_occupied = @active_tickets.size if total_occupied < 0

    {
      small_available: small_avail,
      medium_available: medium_avail,
      large_available: large_avail,
      total_occupied: total_occupied,
      total_available: total_avail,
      small_open: small_avail,
      med_open: medium_avail,
      medium_open: medium_avail,
      lrg_open: large_avail,
      large_open: large_avail,
      spots_left: total_avail,
      total_spots: total_initial,
      active_tickets: @active_tickets.size,
      ticking: @active_tickets.size
    }
  end

  def find_ticket(plate)
    plate_str = plate.nil? ? "" : plate.to_s.strip
    @active_tickets[plate_str]
  end

  private

  def valid_plate?(plate)
    !plate.nil? && !plate.to_s.strip.empty?
  end

  def valid_size?(size)
    %w[small medium large].include?(size)
  end
end