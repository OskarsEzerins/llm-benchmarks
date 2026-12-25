require 'securerandom'

class ParkingGarage
  SPOT_KEYS = {
    'small' => :small_spot,
    'medium' => :medium_spot,
    'large' => :large_spot
  }.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small = normalize_spot_count(small)
    @medium = normalize_spot_count(medium)
    @large = normalize_spot_count(large)

    @parking_spots = {
      small_spot: [],
      medium_spot: [],
      large_spot: []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_license_plate(license_plate_no)
    size = normalize_car_size(car_size)

    return parking_status unless plate && size
    return parking_status if parked_plate?(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small.positive?
        park_car(car, 'small')
      elsif @medium.positive?
        park_car(car, 'medium')
      elsif @large.positive?
        park_car(car, 'large')
      else
        parking_status
      end
    when 'medium'
      if @medium.positive?
        park_car(car, 'medium')
      elsif @large.positive?
        park_car(car, 'large')
      else
        shuffle_medium(car)
      end
    when 'large'
      if @large.positive?
        park_car(car, 'large')
      else
        shuffle_large(car)
      end
    else
      parking_status
    end
  end

  def exit_car(license_plate_no)
    plate = normalize_license_plate(license_plate_no)
    return exit_status unless plate

    SPOT_KEYS.each do |spot_type, spot_key|
      car = @parking_spots[spot_key].find { |parked_car| parked_car[:plate] == plate }
      next unless car

      @parking_spots[spot_key].delete(car)
      increment_availability(spot_type)
      return exit_status(plate)
    end

    exit_status
  end

  def shuffle_medium(car)
    return parking_status unless @small.positive?

    [:medium_spot, :large_spot].each do |source_key|
      victim = @parking_spots[source_key].find { |parked_car| parked_car[:size] == 'small' }
      next unless victim

      @parking_spots[source_key].delete(victim)
      @parking_spots[:small_spot] << victim
      @small -= 1

      @parking_spots[source_key] << car
      spot_type = source_key == :medium_spot ? 'medium' : 'large'
      return parking_status(car, spot_type)
    end

    parking_status
  end

  def shuffle_large(car)
    return parking_status unless @medium.positive?

    medium_car = @parking_spots[:large_spot].find do |parked_car|
      parked_car[:size] == 'medium'
    end
    return parking_status unless medium_car

    @parking_spots[:large_spot].delete(medium_car)
    @parking_spots[:medium_spot] << medium_car
    @medium -= 1

    @parking_spots[:large_spot] << car
    parking_status(car, 'large')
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

  private

  def normalize_spot_count(count)
    value = count.respond_to?(:to_i) ? count.to_i : 0
    [value, 0].max
  end

  def normalize_license_plate(license_plate_no)
    return nil if license_plate_no.nil?

    plate = license_plate_no.to_s.strip
    plate.empty? ? nil : plate
  end

  def normalize_car_size(car_size)
    size = car_size.to_s.strip.downcase
    SPOT_KEYS.key?(size) ? size : nil
  end

  def parked_plate?(plate)
    @parking_spots.values.any? do |cars|
      cars.any? { |car| car[:plate] == plate }
    end
  end

  def park_car(car, spot_type)
    @parking_spots[SPOT_KEYS.fetch(spot_type)] << car

    case spot_type
    when 'small'
      @small -= 1
    when 'medium'
      @medium -= 1
    when 'large'
      @large -= 1
    end

    parking_status(car, spot_type)
  end

  def increment_availability(spot_type)
    case spot_type
    when 'small'
      @small += 1
    when 'medium'
      @medium += 1
    when 'large'
      @large += 1
    end
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = license_plate.to_s.strip
    @car_size = car_size.to_s.strip.downcase
    @entry_time = entry_time || Time.now
  end

  def duration_hours
    (Time.now - @entry_time) / 3600.0
  end

  def valid?
    duration_hours <= 24.0
  end

  def license_plate_no
    @license_plate
  end

  def ticket_id
    @id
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

  GRACE_PERIOD_HOURS = 0.25

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.strip.downcase
    rate = RATES[size]
    return 0.0 unless rate

    duration = Float(duration_hours)
    return 0.0 unless duration.finite?
    return 0.0 if duration <= GRACE_PERIOD_HOURS

    total = duration.ceil * rate
    [total.to_f, MAX_FEE.fetch(size)].min.to_f
  rescue ArgumentError, TypeError, RangeError
    0.0
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :tickets

  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0, **options)
    small_spots = options.fetch(:small_spots, small_spots)
    medium_spots = options.fetch(:medium_spots, medium_spots)
    large_spots = options.fetch(:large_spots, large_spots)

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @tickets = {}
  end

  def admit_car(plate, size)
    normalized_plate = normalize_plate(plate)
    result = @garage.admit_car(normalized_plate, size)

    if result.include?(' is parked at ')
      ticket = ParkingTicket.new(normalized_plate, size)
      @tickets[normalized_plate] = ticket

      {
        success: true,
        message: result,
        ticket: ticket
      }
    else
      {
        success: false,
        message: result
      }
    end
  end

  def exit_car(plate)
    normalized_plate = normalize_plate(plate)
    ticket = @tickets[normalized_plate]

    unless ticket
      return {
        success: false,
        message: 'Car not found'
      }
    end

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    result = @garage.exit_car(normalized_plate)

    if result == 'Car not found'
      return {
        success: false,
        message: result
      }
    end

    @tickets.delete(normalized_plate)

    {
      success: true,
      message: result,
      fee: fee.to_f,
      duration_hours: duration.to_f
    }
  end

  def garage_status
    small_available = @garage.small
    medium_available = @garage.medium
    large_available = @garage.large

    {
      small_available: small_available,
      medium_available: medium_available,
      large_available: large_available,
      total_occupied: @garage.parking_spots.values.sum(&:length),
      total_available: small_available + medium_available + large_available
    }
  end

  def find_ticket(plate)
    @tickets[normalize_plate(plate)]
  end

  def active_tickets
    @tickets
  end

  private

  def normalize_plate(plate)
    plate.to_s.strip
  end
end