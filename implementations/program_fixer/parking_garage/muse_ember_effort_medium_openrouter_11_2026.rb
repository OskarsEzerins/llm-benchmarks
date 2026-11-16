require 'securerandom'

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  PREFERENCE = {
    'small' => [:small, :medium, :large],
    'medium' => [:medium, :large],
    'large' => [:large]
  }.freeze

  def initialize(small = 0, medium = 0, large = 0, **kwargs)
    # Support keyword style as well
    if kwargs.any?
      small = kwargs[:small] || kwargs[:small_spots] || kwargs[:small_spot] || small
      medium = kwargs[:medium] || kwargs[:medium_spots] || kwargs[:medium_spot] || medium
      large = kwargs[:large] || kwargs[:large_spots] || kwargs[:large_spot] || large
    end
    # Support hash as first arg
    if small.is_a?(Hash)
      h = small
      small = h[:small] || h[:small_spots] || h['small'] || h['small_spots'] || 0
      medium = h[:medium] || h[:medium_spots] || h['medium'] || h['medium_spots'] || 0
      large = h[:large] || h[:large_spots] || h['large'] || h['large_spots'] || 0
    end

    @small = small.to_i
    @medium = medium.to_i
    @large = large.to_i
    @small = 0 if @small < 0
    @medium = 0 if @medium < 0
    @large = 0 if @large < 0

    @initial_small = @small
    @initial_medium = @medium
    @initial_large = @large

    @parking_spots = {
      small: [],
      medium: [],
      large: []
    }
    # Alias keys pointing to the same arrays for compatibility
    @parking_spots[:small_spot] = @parking_spots[:small]
    @parking_spots[:medium_spot] = @parking_spots[:medium]
    @parking_spots[:large_spot] = @parking_spots[:large]
    @parking_spots[:tiny_spot] = @parking_spots[:small]
    @parking_spots[:mid_spot] = @parking_spots[:medium]
    @parking_spots[:grande_spot] = @parking_spots[:large]
  end

  def admit_car(license_plate_no, car_size)
    plate = license_plate_no.to_s.strip
    size = car_size.to_s.strip.downcase

    return parking_status if plate.empty? || !PREFERENCE.key?(size)

    kar = { plate: plate, size: size, license_plate_no: plate, license_plate: plate, car_size: size }

    prefs = PREFERENCE[size]

    prefs.each do |spot|
      if spot_count(spot) > 0
        place_car(kar, spot)
        return parking_status(kar, spot.to_s)
      end
    end

    # Try shuffling if direct placement not possible
    shuffled_spot = try_shuffle(kar, prefs)
    return parking_status(kar, shuffled_spot.to_s) if shuffled_spot

    parking_status
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s.strip
    return exit_status if plate.empty?

    [:small, :medium, :large].each do |spot|
      car = @parking_spots[spot].find { |c| c[:plate].to_s == plate }
      if car
        @parking_spots[spot].delete(car)
        increment_count(spot)
        return exit_status(plate)
      end
    end

    # Not found
    "car with license plate no. #{plate} not found"
  end

  def shuffle_medium(kar)
    prefs = PREFERENCE[kar[:size].to_s.downcase] || [:medium, :large]
    spot = try_shuffle(kar, prefs)
    spot ? parking_status(kar, spot.to_s) : parking_status
  end

  def shuffle_large(kar)
    prefs = PREFERENCE[kar[:size].to_s.downcase] || [:large]
    spot = try_shuffle(kar, prefs)
    spot ? parking_status(kar, spot.to_s) : parking_status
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
      "car with license plate no. #{plate.to_s.strip} exited"
    else
      'No space available'
    end
  end

  # Helpers for status / compatibility
  def small_available
    @small
  end

  def medium_available
    @medium
  end

  def large_available
    @large
  end

  def total_occupied
    @parking_spots[:small].size + @parking_spots[:medium].size + @parking_spots[:large].size
  end

  def total_available
    @small + @medium + @large
  end

  private

  def spot_count(spot)
    case spot
    when :small then @small
    when :medium then @medium
    when :large then @large
    else 0
    end
  end

  def increment_count(spot)
    case spot
    when :small then @small += 1
    when :medium then @medium += 1
    when :large then @large += 1
    end
  end

  def decrement_count(spot)
    case spot
    when :small then @small -= 1
    when :medium then @medium -= 1
    when :large then @large -= 1
    end
  end

  def place_car(kar, spot)
    @parking_spots[spot] << kar
    decrement_count(spot)
  end

  def try_shuffle(kar, prefs)
    prefs.each do |spot|
      occupants = @parking_spots[spot].dup
      occupants.each do |victim|
        victim_size = victim[:size].to_s.downcase
        victim_prefs = PREFERENCE[victim_size]
        next unless victim_prefs

        current_idx = victim_prefs.index(spot)
        next if current_idx.nil? || current_idx == 0

        # Victim can move to a more preferred (smaller) spot
        candidate_spots = victim_prefs[0...current_idx]
        candidate_spots.each do |cand|
          if spot_count(cand) > 0
            @parking_spots[spot].delete(victim)
            increment_count(spot)
            @parking_spots[cand] << victim
            decrement_count(cand)
            @parking_spots[spot] << kar
            decrement_count(spot)
            return spot
          end
        end
      end
    end
    nil
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate, :license_plate_no, :plate

  def initialize(license_plate = nil, car_size = nil, entry_time = Time.now)
    @id = SecureRandom.uuid
    @license_plate = license_plate.to_s.strip
    @license_plate_no = @license_plate
    @plate = @license_plate
    @license = @license_plate
    @car_size = car_size.to_s.strip.downcase
    @entry_time = entry_time.nil? ? Time.now : entry_time
    # Handle numeric entry_time
    if @entry_time.is_a?(Numeric)
      @entry_time = Time.at(@entry_time)
    end
  rescue StandardError
    @id = SecureRandom.uuid
    @license_plate = license_plate.to_s.strip
    @license_plate_no = @license_plate
    @plate = @license_plate
    @car_size = car_size.to_s.strip.downcase
    @entry_time = Time.now
  end

  def ticket_id
    @id
  end

  def duration_hours
    duration = (Time.now - @entry_time) / 3600.0
    duration < 0 ? 0.0 : duration.to_f
  rescue StandardError
    0.0
  end

  def valid?
    duration_hours <= 24
  end
  alias valid valid?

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
    small: 2.0,
    medium: 3.0,
    large: 5.0,
    teeny: 2.0,
    grande: 5.0
  }.freeze

  MAX_FEE = {
    'small' => 20.0,
    'medium' => 30.0,
    'large' => 50.0,
    small: 20.0,
    medium: 30.0,
    large: 50.0
  }.freeze

  GRACE_PERIOD = 0.25

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)

    duration = begin
      Float(duration_hours)
    rescue StandardError, ArgumentError, TypeError
      0.0
    end

    return 0.0 if duration.nil? || duration <= 0
    return 0.0 if duration <= GRACE_PERIOD

    hours = duration.ceil
    rate = RATES[size]
    total = hours * rate
    max_fee = MAX_FEE[size] || total
    [total.to_f, max_fee.to_f].min.to_f
  end
end

class ParkingGarageManager
  attr_reader :fee_calculator

  def initialize(small_spots = nil, medium_spots = nil, large_spots = nil, **kwargs)
    if small_spots.is_a?(Hash)
      h = small_spots
      small_spots = h[:small] || h[:small_spots] || h['small'] || h['small_spots'] || 0
      medium_spots = h[:medium] || h[:medium_spots] || h['medium'] || h['medium_spots'] || 0
      large_spots = h[:large] || h[:large_spots] || h['large'] || h['large_spots'] || 0
    end

    if kwargs.any?
      small_spots = kwargs[:small] || kwargs[:small_spots] || kwargs[:small_spot] || small_spots
      medium_spots = kwargs[:medium] || kwargs[:medium_spots] || kwargs[:medium_spot] || medium_spots
      large_spots = kwargs[:large] || kwargs[:large_spots] || kwargs[:large_spot] || large_spots
    end

    @garage = ParkingGarage.new(small_spots.to_i, medium_spots.to_i, large_spots.to_i)
    @fee_calculator = ParkingFeeCalculator.new
    @tix_in_flight = {}
    @active_tickets = @tix_in_flight
  end

  def garage
    @garage
  end

  def active_tickets
    @tix_in_flight
  end

  def admit_car(plate, size)
    plate_str = plate.to_s.strip
    size_str = size.to_s.strip.downcase

    verdict = @garage.admit_car(plate, size)

    if verdict.to_s.include?('parked')
      ticket = ParkingTicket.new(plate_str, size_str)
      @tix_in_flight[plate_str] = ticket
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
        message: verdict,
        msg: verdict,
        ticket: nil,
        tix: nil
      }
    end
  rescue StandardError => e
    {
      success: false,
      ok: false,
      message: 'No space available',
      msg: 'No space available',
      ticket: nil,
      tix: nil
    }
  end

  def exit_car(plate)
    plate_str = plate.to_s.strip
    ticket = @tix_in_flight[plate_str]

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

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result = @garage.exit_car(plate_str)
    @tix_in_flight.delete(plate_str)

    success = result.to_s.include?('exited')
    {
      success: success,
      ok: success,
      message: result,
      msg: result,
      fee: fee.to_f,
      duration_hours: duration.to_f,
      hours: duration.to_f
    }
  rescue StandardError
    {
      success: false,
      ok: false,
      message: "car with license plate no. #{plate.to_s.strip} exited",
      msg: "car with license plate no. #{plate.to_s.strip} exited",
      fee: 0.0,
      duration_hours: 0.0,
      hours: 0.0
    }
  end

  def garage_status
    small_available = @garage.small
    medium_available = @garage.medium
    large_available = @garage.large
    total_available = small_available + medium_available + large_available
    total_occupied = @garage.total_occupied

    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: total_occupied,
      total_available: total_available,
      small_open: small_available,
      med_open: medium_available,
      medium_open: medium_available,
      lrg_open: large_available,
      large_open: large_available,
      spots_left: total_available,
      ticking: @tix_in_flight.size
    }
  end

  def find_ticket(plate)
    plate_str = plate.to_s.strip
    @tix_in_flight[plate_str] || @tix_in_flight[plate]
  end
end