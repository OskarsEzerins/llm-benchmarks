require 'securerandom'

class ParkingGarage
  SIZES = %w[small medium large].freeze

  # Spot types each car size may use, in order of preference
  PREFERENCES = {
    'small'  => %w[small medium large],
    'medium' => %w[medium large],
    'large'  => %w[large]
  }.freeze

  attr_reader :capacity

  def self.normalize_plate(value)
    return nil if value.nil?

    plate = value.to_s.strip
    plate.empty? ? nil : plate
  end

  def self.normalize_size(value)
    return nil unless value.is_a?(String) || value.is_a?(Symbol)

    size = value.to_s.strip.downcase
    SIZES.include?(size) ? size : nil
  end

  def initialize(small = 0, medium = 0, large = 0)
    @capacity = {
      'small'  => self.class.send(:to_count, small),
      'medium' => self.class.send(:to_count, medium),
      'large'  => self.class.send(:to_count, large)
    }
    @spots = { 'small' => [], 'medium' => [], 'large' => [] }
    @cars  = {} # plate => { plate:, size:, spot: }
  end

  def admit_car(license_plate_no, car_size)
    plate = self.class.normalize_plate(license_plate_no)
    size  = self.class.normalize_size(car_size)

    return 'Invalid license plate' unless plate
    return 'Invalid car size' unless size
    return "car with license plate no. #{plate} is already parked" if @cars.key?(plate)

    spot = PREFERENCES[size].find { |type| available(type).positive? }
    spot ||= 'large' if size == 'large' && shuffle_for_large
    spot ||= 'medium' if size == 'medium' && shuffle_for_medium

    return 'No space available' unless spot

    park(plate, size, spot)
    "car with license plate no. #{plate} is parked at #{spot}"
  end

  def exit_car(license_plate_no)
    plate = self.class.normalize_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    record = @cars.delete(plate)
    return "car with license plate no. #{plate} not found" unless record

    @spots[record[:spot]].delete(plate)
    "car with license plate no. #{plate} exited"
  end

  def parked?(license_plate_no)
    plate = self.class.normalize_plate(license_plate_no)
    !plate.nil? && @cars.key?(plate)
  end

  def spot_for(license_plate_no)
    plate = self.class.normalize_plate(license_plate_no)
    @cars[plate]&.fetch(:spot)
  end

  def available(type)
    @capacity[type] - @spots[type].size
  end

  def status
    {
      small_available:  available('small'),
      medium_available: available('medium'),
      large_available: available('large'),
      total_occupied:  @cars.size,
      total_available: SIZES.sum { |type| available(type) }
    }
  end

  private

  def self.to_count(value)
    count = begin
      Integer(value)
    rescue ArgumentError, TypeError
      0
    end
    [count, 0].max
  end
  private_class_method :to_count

  def park(plate, size, spot)
    @spots[spot] << plate
    @cars[plate] = { plate: plate, size: size, spot: spot }
  end

  # Large car needs a large spot: move a medium car out of a large spot into a free medium spot.
  def shuffle_for_large
    candidate = @spots['large'].find { |plate| @cars[plate][:size] == 'medium' }
    return false unless candidate && available('medium').positive?

    relocate(candidate, 'medium')
    true
  end

  # Medium car needs a medium spot: move a small car out of a medium spot into a free small spot.
  def shuffle_for_medium
    candidate = @spots['medium'].find { |plate| @cars[plate][:size] == 'small' }
    return false unless candidate && available('small').positive?

    relocate(candidate, 'small')
    true
  end

  def relocate(plate, new_spot)
    old_spot = @cars[plate][:spot]
    @spots[old_spot].delete(plate)
    @spots[new_spot] << plate
    @cars[plate][:spot] = new_spot
  end
end

class ParkingTicket
  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = SecureRandom.uuid
    @license_plate = ParkingGarage.normalize_plate(license_plate).to_s
    @car_size      = (ParkingGarage.normalize_size(car_size) || car_size.to_s).to_s
    @entry_time    = entry_time
  end

  def duration_hours(now = Time.now)
    [(now - entry_time) / 3600.0, 0.0].max
  end

  def valid?(now = Time.now)
    duration_hours(now) < 24.0
  end

  def to_s
    "#<ParkingTicket #{id} plate=#{license_plate} size=#{car_size}>"
  end
end

class ParkingFeeCalculator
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

  GRACE_HOURS = 0.25

  def calculate_fee(car_size, duration_hours)
    size = ParkingGarage.normalize_size(car_size)
    return 0.0 unless size

    hours = begin
      Float(duration_hours)
    rescue ArgumentError, TypeError
      return 0.0
    end

    return 0.0 if hours.nan? || hours.infinite? || hours <= GRACE_HOURS

    billable_hours = (hours - GRACE_HOURS).ceil
    fee = billable_hours * RATES[size]
    [fee, DAILY_MAX[size]].min.to_f
  end
end

class ParkingGarageManager
  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0, **options)
    small_spots  = options.fetch(:small_spots, small_spots)
    medium_spots = options.fetch(:medium_spots, medium_spots)
    large_spots  = options.fetch(:large_spots, large_spots)

    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingGarage.normalize_plate(license_plate_no)
    size  = ParkingGarage.normalize_size(car_size)

    return admit_failure('Invalid license plate') unless plate
    return admit_failure('Invalid car size') unless size
    return admit_failure("car with license plate no. #{plate} is already parked") if @active_tickets.key?(plate)

    message = @garage.admit_car(plate, size)
    return admit_failure(message) unless @garage.parked?(plate)

    ticket = ParkingTicket.new(plate, size)
    @active_tickets[plate] = ticket

    { success: true, message: message, ticket: ticket }
  end

  def exit_car(license_plate_no)
    plate = ParkingGarage.normalize_plate(license_plate_no)
    return exit_failure('Invalid license plate') unless plate

    ticket = @active_tickets[plate]
    return exit_failure("car with license plate no. #{plate} not found") unless ticket

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message  = @garage.exit_car(plate)

    @active_tickets.delete(plate)

    { success: true, message: message, fee: fee, duration_hours: duration }
  end

  def garage_status
    @garage.status
  end

  def find_ticket(license_plate_no)
    plate = ParkingGarage.normalize_plate(license_plate_no)
    plate ? @active_tickets[plate] : nil
  end

  def active_tickets
    @active_tickets.dup
  end

  private

  def admit_failure(message)
    { success: false, message: message, ticket: nil }
  end

  def exit_failure(message)
    { success: false, message: message, fee: 0.0, duration_hours: 0.0 }
  end
end