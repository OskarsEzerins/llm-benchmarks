require 'securerandom'

class ParkingGarage
  SIZES = %w[small medium large].freeze

  # Spot types each car size may use, in order of preference
  PREFERENCES = {
    'small'  => %w[small medium large],
    'medium' => %w[medium large],
    'large'  => %w[large]
  }.freeze

  class << self
    def normalize_plate(license_plate_no)
      return nil if license_plate_no.nil?

      plate = license_plate_no.to_s.strip
      plate.empty? ? nil : plate
    end

    def normalize_size(car_size)
      return nil if car_size.nil?

      size = car_size.to_s.strip.downcase
      SIZES.include?(size) ? size : nil
    end
  end

  def initialize(small = 0, medium = 0, large = 0)
    @capacity = {
      'small'  => count_from(small),
      'medium' => count_from(medium),
      'large'  => count_from(large)
    }
    @occupants = SIZES.to_h { |type| [type, []] }
    @cars = {}
  end

  def small
    available_spots('small')
  end

  def medium
    available_spots('medium')
  end

  def large
    available_spots('large')
  end

  def available_spots(spot_type)
    type = self.class.normalize_size(spot_type)
    return 0 unless type

    @capacity[type] - @occupants[type].size
  end

  def total_spots
    @capacity.values.sum
  end

  def occupied_spots
    @cars.size
  end

  def parked?(license_plate_no)
    plate = self.class.normalize_plate(license_plate_no)
    !plate.nil? && @cars.key?(plate)
  end

  def admit_car(license_plate_no, car_size)
    allocate(license_plate_no, car_size)[:message]
  end

  def exit_car(license_plate_no)
    release(license_plate_no)[:message]
  end

  # Structured allocation result used by the manager
  def allocate(license_plate_no, car_size)
    plate = self.class.normalize_plate(license_plate_no)
    size  = self.class.normalize_size(car_size)

    return failure('Invalid license plate') unless plate
    return failure('Invalid car size', plate: plate) unless size
    if @cars.key?(plate)
      return failure("car with license plate no. #{plate} is already parked", plate: plate, size: size)
    end

    spot = find_free_spot(size) || shuffle_for(size)
    return failure('No space available', plate: plate, size: size) unless spot

    @occupants[spot] << plate
    @cars[plate] = { size: size, spot: spot }

    {
      success: true,
      message: "car with license plate no. #{plate} is parked at #{spot}",
      plate: plate,
      size: size,
      spot: spot
    }
  end

  # Structured release result used by the manager
  def release(license_plate_no)
    plate = self.class.normalize_plate(license_plate_no)
    return failure('Invalid license plate') unless plate

    car = @cars.delete(plate)
    unless car
      return failure("car with license plate no. #{plate} not found", plate: plate)
    end

    @occupants[car[:spot]].delete(plate)

    {
      success: true,
      message: "car with license plate no. #{plate} exited",
      plate: plate,
      size: car[:size],
      spot: car[:spot]
    }
  end

  private

  def find_free_spot(size)
    PREFERENCES[size].find { |type| available_spots(type).positive? }
  end

  # Frees a spot of a preferred type by relocating an occupant to another free spot
  # it is allowed to use. Returns the freed spot type, or nil if shuffling is impossible.
  def shuffle_for(size)
    PREFERENCES[size].each do |target|
      @occupants[target].each do |occupant|
        occupant_size = @cars[occupant][:size]
        destination = PREFERENCES[occupant_size].find do |type|
          type != target && available_spots(type).positive?
        end
        next unless destination

        move_car(occupant, target, destination)
        return target
      end
    end

    nil
  end

  def move_car(plate, from, to)
    @occupants[from].delete(plate)
    @occupants[to] << plate
    @cars[plate][:spot] = to
  end

  def failure(message, plate: nil, size: nil)
    { success: false, message: message, plate: plate, size: size, spot: nil }
  end

  def count_from(value)
    return 0 unless value.respond_to?(:to_i)

    [value.to_i, 0].max
  end
end

class ParkingTicket
  EXPIRY_HOURS = 24

  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = SecureRandom.uuid
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time
  end

  def duration_hours
    elapsed = (Time.now - entry_time) / 3600.0
    elapsed.negative? ? 0.0 : elapsed
  end

  def valid?
    duration_hours < EXPIRY_HOURS
  end

  def expired?
    !valid?
  end
end

class ParkingFeeCalculator
  GRACE_PERIOD_HOURS = 0.25

  RATES = {
    'small'  => 2.0,
    'medium' => 3.0,
    'large'  => 5.0
  }.freeze

  DAILY_MAX = {
    'small'  => 20.0,
    'medium' => 30.0,
    'large'  => 50.0
  }.freeze

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)

    hours = to_hours(duration_hours)
    return 0.0 if hours.nil? || hours <= GRACE_PERIOD_HOURS

    billable_hours = hours.ceil
    fee = billable_hours * RATES[size]
    [fee, DAILY_MAX[size]].min.to_f
  end

  private

  def to_hours(value)
    hours = Float(value, exception: false)
    return nil unless hours && hours.finite? && hours >= 0

    hours
  end
end

class ParkingGarageManager
  attr_reader :garage

  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0, **options)
    small_spots  = options.fetch(:small_spots, small_spots)
    medium_spots = options.fetch(:medium_spots, medium_spots)
    large_spots  = options.fetch(:large_spots, large_spots)

    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @tickets        = {}
  end

  def admit_car(license_plate_no, car_size)
    verdict = @garage.allocate(license_plate_no, car_size)
    return admit_failure(verdict[:message]) unless verdict[:success]

    ticket = ParkingTicket.new(verdict[:plate], verdict[:size])
    @tickets[verdict[:plate]] = ticket

    { success: true, message: verdict[:message], ticket: ticket }
  end

  def exit_car(license_plate_no)
    plate  = ParkingGarage.normalize_plate(license_plate_no)
    ticket = plate ? @tickets[plate] : nil

    unless ticket
      message = plate ? "car with license plate no. #{plate} not found" : 'Invalid license plate'
      return exit_failure(message)
    end

    released = @garage.release(plate)
    return exit_failure(released[:message]) unless released[:success]

    hours = ticket.duration_hours
    fee   = @fee_calculator.calculate_fee(ticket.car_size, hours)
    @tickets.delete(plate)

    {
      success: true,
      message: released[:message],
      fee: fee,
      duration_hours: hours.round(2)
    }
  end

  def garage_status
    small  = @garage.available_spots('small')
    medium = @garage.available_spots('medium')
    large  = @garage.available_spots('large')

    {
      small_available: small,
      medium_available: medium,
      large_available: large,
      total_occupied: @garage.occupied_spots,
      total_available: small + medium + large
    }
  end

  def find_ticket(license_plate_no)
    plate = ParkingGarage.normalize_plate(license_plate_no)
    plate ? @tickets[plate] : nil
  end

  def active_tickets
    @tickets.values
  end

  private

  def admit_failure(message)
    { success: false, message: message, ticket: nil }
  end

  def exit_failure(message)
    { success: false, message: message, fee: 0.0, duration_hours: 0.0 }
  end
end