require 'securerandom'

class ParkingGarage
  SIZES = %w[small medium large].freeze

  # Preferred spot order for each car size
  SPOT_PREFERENCE = {
    'small'  => %w[small medium large],
    'medium' => %w[medium large],
    'large'  => %w[large]
  }.freeze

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

  def initialize(small, medium, large)
    @capacity = {
      'small'  => non_negative_int(small),
      'medium' => non_negative_int(medium),
      'large'  => non_negative_int(large)
    }
    @available = @capacity.dup
    @cars = {}
  end

  def small
    @available['small']
  end

  def medium
    @available['medium']
  end

  def large
    @available['large']
  end

  def admit_car(license_plate_no, car_size)
    attempt_park(license_plate_no, car_size)[:message]
  end

  # Returns a hash: { success:, spot:, message: }
  def attempt_park(license_plate_no, car_size)
    plate = self.class.normalize_plate(license_plate_no)
    return failure('Invalid license plate') unless plate

    size = self.class.normalize_size(car_size)
    return failure('Invalid car size') unless size

    if @cars.key?(plate)
      return failure("car with license plate no. #{plate} is already parked")
    end

    spot = SPOT_PREFERENCE[size].find { |s| @available[s] > 0 }

    if spot.nil? && size == 'large' && shuffle_for_large
      spot = 'large'
    end

    return failure('No space available') if spot.nil?

    @available[spot] -= 1
    @cars[plate] = { size: size, spot: spot }

    {
      success: true,
      spot: spot,
      message: "car with license plate no. #{plate} is parked at #{spot}"
    }
  end

  def exit_car(license_plate_no)
    plate = self.class.normalize_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    if release_car(plate)
      "car with license plate no. #{plate} exited"
    else
      "No car found with license plate no. #{plate}"
    end
  end

  # Frees the spot held by the given plate. Returns true if a car was removed.
  def release_car(license_plate_no)
    plate = self.class.normalize_plate(license_plate_no)
    return false unless plate

    car = @cars.delete(plate)
    return false unless car

    @available[car[:spot]] += 1
    true
  end

  def status
    {
      small_available:  @available['small'],
      medium_available: @available['medium'],
      large_available:  @available['large'],
      total_occupied:   @cars.size,
      total_available:  @available.values.sum
    }
  end

  private

  # Moves a car currently sitting in a large spot into a smaller spot it is
  # allowed to use, freeing a large spot. Returns true if a car was moved.
  def shuffle_for_large
    @cars.each_value do |car|
      next unless car[:spot] == 'large'

      target = SPOT_PREFERENCE[car[:size]].find do |s|
        s != 'large' && @available[s] > 0
      end
      next unless target

      @available[target] -= 1
      @available['large'] += 1
      car[:spot] = target
      return true
    end

    false
  end

  def failure(message)
    { success: false, spot: nil, message: message }
  end

  def non_negative_int(value)
    number = value.respond_to?(:to_i) ? value.to_i : 0
    number.negative? ? 0 : number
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
    [(Time.now - @entry_time) / 3600.0, 0.0].max
  end

  def valid?
    duration_hours < EXPIRY_HOURS
  end
end

class ParkingFeeCalculator
  HOURLY_RATES = {
    'small'  => 2.0,
    'medium' => 3.0,
    'large'  => 5.0
  }.freeze

  DAILY_MAX = {
    'small'  => 20.0,
    'medium' => 30.0,
    'large'  => 50.0
  }.freeze

  GRACE_PERIOD_HOURS = 0.25

  def calculate_fee(car_size, duration_hours)
    size  = ParkingGarage.normalize_size(car_size)
    hours = normalize_duration(duration_hours)
    return 0.0 if size.nil? || hours.nil?

    billable = hours - GRACE_PERIOD_HOURS
    return 0.0 if billable <= 0

    total = billable.ceil * HOURLY_RATES[size]
    [total, DAILY_MAX[size]].min.to_f
  end

  private

  def normalize_duration(value)
    return nil unless value.is_a?(Numeric) || value.is_a?(String)

    number = Float(value, exception: false)
    return nil unless number && number.finite? && number >= 0

    number
  end
end

class ParkingGarageManager
  def initialize(pos_small = 0, pos_medium = 0, pos_large = 0,
                 small_spots: nil, medium_spots: nil, large_spots: nil)
    @garage         = ParkingGarage.new(small_spots || pos_small,
                                        medium_spots || pos_medium,
                                        large_spots || pos_large)
    @fee_calculator = ParkingFeeCalculator.new
    @tickets        = {}
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingGarage.normalize_plate(license_plate_no)
    return rejected('Invalid license plate') unless plate

    size = ParkingGarage.normalize_size(car_size)
    return rejected('Invalid car size') unless size

    if @tickets.key?(plate)
      return rejected("car with license plate no. #{plate} is already parked")
    end

    outcome = @garage.attempt_park(plate, size)
    return rejected(outcome[:message]) unless outcome[:success]

    ticket = ParkingTicket.new(plate, size)
    @tickets[plate] = ticket

    { success: true, message: outcome[:message], ticket: ticket }
  end

  def exit_car(license_plate_no)
    plate = ParkingGarage.normalize_plate(license_plate_no)
    return exit_rejected('Invalid license plate') unless plate

    ticket = @tickets[plate]
    return exit_rejected("No active ticket for license plate no. #{plate}") unless ticket

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)

    return exit_rejected("No car found with license plate no. #{plate}") unless @garage.release_car(plate)

    @tickets.delete(plate)

    {
      success: true,
      message: "car with license plate no. #{plate} exited",
      fee: fee.to_f,
      duration_hours: duration.round(2)
    }
  end

  def garage_status
    @garage.status
  end

  def find_ticket(license_plate_no)
    plate = ParkingGarage.normalize_plate(license_plate_no)
    plate ? @tickets[plate] : nil
  end

  def active_tickets
    @tickets.values
  end

  private

  def rejected(message)
    { success: false, message: message, ticket: nil }
  end

  def exit_rejected(message)
    { success: false, message: message, fee: 0.0, duration_hours: 0.0 }
  end
end