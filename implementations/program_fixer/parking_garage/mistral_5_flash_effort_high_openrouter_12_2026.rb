require 'securerandom'

module ParkingInputValidator
  VALID_CAR_SIZES = %w[small medium large].freeze

  module_function

  def license_plate(value)
    return nil if value.nil?

    plate = value.to_s.strip
    plate.empty? ? nil : plate
  rescue StandardError
    nil
  end

  def car_size(value)
    return nil if value.nil?

    size = value.to_s.strip.downcase
    VALID_CAR_SIZES.include?(size) ? size : nil
  rescue StandardError
    nil
  end
end

class ParkingGarage
  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small = spot_count(small)
    @medium = spot_count(medium)
    @large = spot_count(large)

    @parking_spots = {
      small: [],
      medium: [],
      large: []
    }
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingInputValidator.license_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    size = ParkingInputValidator.car_size(car_size)
    return 'Invalid car size' unless size

    if parked?(plate)
      return "car with license plate no. #{plate} is already parked"
    end

    car = { plate: plate, size: size }

    case size
    when 'small'
      spot = %w[small medium large].find { |type| available?(type) }
      spot ? park_car(car, spot) : parking_status
    when 'medium'
      spot = %w[medium large].find { |type| available?(type) }
      return park_car(car, spot) if spot

      shuffle_medium(car)
    when 'large'
      return park_car(car, 'large') if available?('large')

      shuffle_large(car)
    end
  end

  def exit_car(license_plate_no)
    plate = ParkingInputValidator.license_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    location = locate_car(plate)
    return exit_status unless location

    car, spot = location
    remove_car(car, spot)
    exit_status(plate)
  end

  def parked?(license_plate_no)
    plate = ParkingInputValidator.license_plate(license_plate_no)
    return false unless plate

    !locate_car(plate).nil?
  end

  def shuffle_medium(car)
    return parking_status unless available?('small')

    %w[medium large].each do |source|
      victim = @parking_spots[source.to_sym].find do |parked_car|
        parked_car[:size] == 'small'
      end
      next unless victim

      remove_car(victim, source)
      park_car(victim, 'small')
      return park_car(car, source)
    end

    parking_status
  end

  def shuffle_large(car)
    @parking_spots[:large].each do |victim|
      targets = case victim[:size]
                when 'medium'
                  %w[medium]
                when 'small'
                  %w[small medium]
                else
                  []
                end

      target = targets.find { |type| available?(type) }
      next unless target

      remove_car(victim, 'large')
      park_car(victim, target)
      return park_car(car, 'large')
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    return 'No space available' unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    return 'No car found' if plate.nil? || plate.to_s.strip.empty?

    "car with license plate no. #{plate} exited"
  end

  private

  def spot_count(value)
    count = Integer(value)
    [count, 0].max
  rescue StandardError
    0
  end

  def locate_car(plate)
    @parking_spots.each do |spot, cars|
      car = cars.find { |parked_car| parked_car[:plate].to_s == plate }
      return [car, spot.to_s] if car
    end

    nil
  end

  def available?(spot)
    public_send(spot).positive?
  end

  def adjust_availability(spot, amount)
    updated_count = public_send(spot) + amount
    instance_variable_set("@#{spot}", updated_count)
  end

  def park_car(car, spot)
    return parking_status unless available?(spot)

    @parking_spots[spot.to_sym] << car
    adjust_availability(spot, -1)
    parking_status(car, spot)
  end

  def remove_car(car, spot)
    cars = @parking_spots[spot.to_sym]
    removed_car = cars.delete(car)
    adjust_availability(spot, 1) if removed_car
    removed_car
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = SecureRandom.uuid
    @license_plate = license_plate.to_s.strip
    @car_size = car_size.to_s.strip.downcase
    @entry_time = entry_time || Time.now
  end

  def license_plate_no
    @license_plate
  end

  def duration_hours
    ((Time.now - @entry_time) / 3600.0).to_f
  rescue StandardError
    0.0
  end

  def valid?
    duration = duration_hours
    duration.finite? && duration >= 0.0 && duration < 24.0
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

  GRACE_PERIOD = 0.25

  def calculate_fee(car_size, duration_hours)
    size = ParkingInputValidator.car_size(car_size)
    duration = valid_duration(duration_hours)
    return 0.0 unless size && duration
    return 0.0 if duration <= GRACE_PERIOD

    billable_hours = (duration - GRACE_PERIOD).ceil
    total = billable_hours * RATES[size]
    [total, MAX_FEE[size]].min.to_f
  end

  private

  def valid_duration(value)
    return nil if value.nil?

    duration = Float(value)
    return nil unless duration.finite? && duration >= 0.0

    duration
  rescue StandardError
    nil
  end
end

class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :active_tickets

  def initialize(small_spots = 0, medium_spots = 0, large_spots = 0, **options)
    if small_spots.is_a?(Hash)
      options = small_spots.merge(options)
      small_spots = 0
    end

    small_spots = options.fetch(:small_spots) do
      options.fetch(:small, small_spots)
    end
    medium_spots = options.fetch(:medium_spots) do
      options.fetch(:medium, medium_spots)
    end
    large_spots = options.fetch(:large_spots) do
      options.fetch(:large, large_spots)
    end

    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    normalized_plate = ParkingInputValidator.license_plate(plate)
    unless normalized_plate
      return { success: false, message: 'Invalid license plate' }
    end

    normalized_size = ParkingInputValidator.car_size(size)
    return { success: false, message: 'Invalid car size' } unless normalized_size

    if @active_tickets.key?(normalized_plate) || @garage.parked?(normalized_plate)
      return {
        success: false,
        message: "car with license plate no. #{normalized_plate} is already parked"
      }
    end

    message = @garage.admit_car(normalized_plate, normalized_size)

    if message.include?(' is parked at ')
      ticket = ParkingTicket.new(normalized_plate, normalized_size)
      @active_tickets[normalized_plate] = ticket
      { success: true, message: message, ticket: ticket }
    else
      { success: false, message: message }
    end
  end

  def exit_car(plate)
    normalized_plate = ParkingInputValidator.license_plate(plate)
    unless normalized_plate
      return { success: false, message: 'Invalid license plate' }
    end

    ticket = @active_tickets[normalized_plate]
    unless ticket
      return { success: false, message: 'No active ticket found' }
    end

    return { success: false, message: 'Ticket expired' } unless ticket.valid?

    duration = ticket.duration_hours.to_f
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(normalized_plate)
    expected_message = "car with license plate no. #{normalized_plate} exited"

    unless message == expected_message
      return { success: false, message: message }
    end

    @active_tickets.delete(normalized_plate)

    {
      success: true,
      message: message,
      fee: fee.to_f,
      duration_hours: duration
    }
  end

  def garage_status
    total_occupied = @garage.parking_spots.values.inject(0) do |total, cars|
      total + cars.length
    end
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
    normalized_plate = ParkingInputValidator.license_plate(plate)
    normalized_plate ? @active_tickets[normalized_plate] : nil
  end
end