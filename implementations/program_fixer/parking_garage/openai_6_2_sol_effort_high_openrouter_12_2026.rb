# frozen_string_literal: true

require 'securerandom'

module ParkingInput
  SIZES = %w[small medium large].freeze

  module_function

  def license_plate(value)
    plate = value.to_s.strip
    plate.empty? ? nil : plate
  end

  def car_size(value)
    return nil unless value.is_a?(String)

    size = value.downcase
    SIZES.include?(size) ? size : nil
  end
end

class ParkingGarage
  SPOT_KEYS = {
    'small' => :small_spot,
    'medium' => :medium_spot,
    'large' => :large_spot
  }.freeze

  PREFERENCES = {
    'small' => %w[small medium large].freeze,
    'medium' => %w[medium large].freeze,
    'large' => %w[large].freeze
  }.freeze

  attr_reader :parking_spots

  def initialize(small, medium, large)
    @capacities = {
      'small' => capacity(small),
      'medium' => capacity(medium),
      'large' => capacity(large)
    }
    @parking_spots = { small_spot: [], medium_spot: [], large_spot: [] }
  end

  def small
    available('small')
  end

  def medium
    available('medium')
  end

  def large
    available('large')
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingInput.license_plate(license_plate_no)
    size = ParkingInput.car_size(car_size)
    return 'Invalid license plate' unless plate
    return 'Invalid car size' unless size
    return 'Car already parked' if @parking_spots.values.any? do |cars|
      cars.any? { |car| car[:plate] == plate }
    end

    preferences = PREFERENCES.fetch(size)
    spot = preferences.find { |type| available(type).positive? }
    spot ||= preferences.find { |type| make_room(type) }
    return parking_status unless spot

    car = { plate: plate.freeze, size: size.freeze }.freeze
    cars_at(spot) << car
    yield car if block_given?
    parking_status(car, spot)
  end

  def exit_car(license_plate_no)
    plate = ParkingInput.license_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    @parking_spots.each_value do |cars|
      index = cars.index { |car| car[:plate] == plate }
      next if index.nil?

      car = cars.delete_at(index)
      yield car if block_given?
      return exit_status(plate)
    end

    exit_status
  end

  def parking_status(car = nil, space = nil)
    return 'No space available' unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    return 'Car not found' unless plate

    "car with license plate no. #{plate} exited"
  end

  private

  def capacity(value)
    [Integer(value, exception: false) || 0, 0].max
  end

  def cars_at(type)
    @parking_spots.fetch(SPOT_KEYS.fetch(type))
  end

  def available(type)
    @capacities.fetch(type) - cars_at(type).length
  end

  def make_room(type)
    return true if available(type).positive?

    cars = cars_at(type)
    cars.each_with_index do |car, index|
      # Only move toward smaller compatible spots, so a shuffle cannot cycle.
      smaller_spots = PREFERENCES.fetch(car[:size]).take_while { |spot| spot != type }
      destination = smaller_spots.find { |spot| make_room(spot) }
      next unless destination

      cars_at(destination) << cars.delete_at(index)
      return true
    end

    false
  end
end

class ParkingTicket
  VALIDITY_HOURS = 24.0

  attr_reader :id, :license_plate, :car_size, :entry_time
  alias license_plate_no license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = SecureRandom.uuid.freeze
    @license_plate = ParkingInput.license_plate(license_plate).freeze
    @car_size = ParkingInput.car_size(car_size).freeze
    @entry_time = entry_time
  end

  def duration_hours
    (Time.now - @entry_time) / 3600.0
  end

  def valid?
    hours = duration_hours
    hours >= 0.0 && hours < VALIDITY_HOURS
  end
end

class ParkingFeeCalculator
  GRACE_HOURS = 0.25

  RATES = { 'small' => 2.0, 'medium' => 3.0, 'large' => 5.0 }.freeze
  MAX_FEE = { 'small' => 20.0, 'medium' => 30.0, 'large' => 50.0 }.freeze

  def calculate_fee(car_size, duration_hours)
    size = ParkingInput.car_size(car_size)
    return 0.0 unless size && duration_hours.is_a?(Numeric) && duration_hours.real?

    hours = duration_hours.to_f
    return 0.0 unless hours.finite? && hours > GRACE_HOURS

    billable_hours = (hours - GRACE_HOURS).ceil
    [billable_hours * RATES.fetch(size), MAX_FEE.fetch(size)].min
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    ticket = nil
    message = @garage.admit_car(plate, size) do |car|
      ticket = ParkingTicket.new(car.fetch(:plate), car.fetch(:size))
      @active_tickets[ticket.license_plate] = ticket
    end

    return { success: false, message: message } unless ticket

    { success: true, message: message, ticket: ticket }
  end

  def exit_car(plate)
    license_plate = ParkingInput.license_plate(plate)
    return { success: false, message: 'Invalid license plate' } unless license_plate

    ticket = @active_tickets[license_plate]
    return { success: false, message: 'Car not found' } unless ticket

    exited = false
    message = @garage.exit_car(license_plate) { exited = true }
    return { success: false, message: message } unless exited

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    @active_tickets.delete(license_plate)

    { success: true, message: message, fee: fee, duration_hours: duration }
  end

  def garage_status
    small = @garage.small
    medium = @garage.medium
    large = @garage.large

    {
      small_available: small,
      medium_available: medium,
      large_available: large,
      total_occupied: @active_tickets.size,
      total_available: small + medium + large
    }
  end

  def find_ticket(plate)
    @active_tickets[ParkingInput.license_plate(plate)]
  end
end