require 'securerandom'

class ParkingGarage
  SIZES = %w[small medium large].freeze
  SPOT_KEYS = { 'small' => :small_spot, 'medium' => :medium_spot, 'large' => :large_spot }.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def initialize(small, medium, large)
    @small, @medium, @large = [small, medium, large].map { |n| [n.to_i, 0].max }
    @parking_spots = { small_spot: [], medium_spot: [], large_spot: [] }
  end

  def admit_car(license_plate_no, car_size)
    plate = normalize_plate(license_plate_no)
    size = normalize_size(car_size)
    return 'Invalid license plate' unless plate
    return 'Invalid car size' unless size
    return 'Car already parked' if parked?(plate)

    car = { plate: plate, size: size }
    spot = available_spot(size)
    unless spot
      compact_spots
      spot = available_spot(size)
    end
    return parking_status unless spot

    park_in(car, spot)
    parking_status(car, spot)
  end

  def exit_car(license_plate_no)
    plate = normalize_plate(license_plate_no)
    return 'Invalid license plate' unless plate

    SIZES.each do |spot|
      cars = @parking_spots[SPOT_KEYS[spot]]
      index = cars.index { |car| car[:plate] == plate }
      next unless index

      cars.delete_at(index)
      change_available(spot, 1)
      return exit_status(plate)
    end
    'Car not found'
  end

  def shuffle_medium(car)
    compact_spots
    spot = available_spot('medium')
    return parking_status unless spot

    park_in(car, spot)
    parking_status(car, spot)
  end

  def shuffle_large(car)
    compact_spots
    spot = available_spot('large')
    return parking_status unless spot

    park_in(car, spot)
    parking_status(car, spot)
  end

  def parking_status(car = nil, space = nil)
    return 'No space available' unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    plate ? "car with license plate no. #{plate} exited" : 'Car not found'
  end

  private

  def normalize_plate(value)
    return nil if value.nil?

    plate = value.to_s
    plate.strip.empty? ? nil : plate
  end

  def normalize_size(value)
    return nil if value.nil?

    size = value.to_s.downcase.strip
    SIZES.include?(size) ? size : nil
  end

  def parked?(plate)
    @parking_spots.values.any? { |cars| cars.any? { |car| car[:plate] == plate } }
  end

  def available_spot(size)
    SIZES.drop(SIZES.index(size)).find { |spot| public_send(spot).positive? }
  end

  def change_available(spot, amount)
    variable = :"@#{spot}"
    instance_variable_set(variable, instance_variable_get(variable) + amount)
  end

  def park_in(car, spot)
    @parking_spots[SPOT_KEYS[spot]] << car
    change_available(spot, -1)
  end

  def compact_spots
    loop do
      moved = false
      SIZES.reverse_each do |current|
        cars = @parking_spots[SPOT_KEYS[current]]
        car = cars.find do |candidate|
          destination = available_spot(candidate[:size])
          destination && SIZES.index(destination) < SIZES.index(current)
        end
        next unless car

        destination = available_spot(car[:size])
        cars.delete(car)
        change_available(current, 1)
        park_in(car, destination)
        moved = true
        break
      end
      break unless moved
    end
  end
end

class ParkingTicket
  attr_reader :id, :entry_time, :car_size, :license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = SecureRandom.uuid
    @license_plate = license_plate.nil? ? '' : license_plate.to_s
    @car_size = car_size.nil? ? '' : car_size.to_s.downcase.strip
    @entry_time = entry_time
  end

  def duration_hours
    (Time.now - @entry_time) / 3600.0
  end

  def valid?
    duration = duration_hours
    duration >= 0 && duration <= 24.0
  end
end

class ParkingFeeCalculator
  RATES = { 'small' => 2.0, 'medium' => 3.0, 'large' => 5.0 }.freeze
  MAX_FEE = { 'small' => 20.0, 'medium' => 30.0, 'large' => 50.0 }.freeze

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.downcase.strip
    return 0.0 unless RATES.key?(size)
    return 0.0 unless duration_hours.is_a?(Numeric) && duration_hours.real?

    duration = duration_hours.to_f
    return 0.0 unless duration.finite? && duration.positive?
    return 0.0 if duration <= 0.25

    full_days = (duration / 24).floor
    remaining = duration - full_days * 24
    (full_days * MAX_FEE[size] + [remaining.ceil * RATES[size], MAX_FEE[size]].min).to_f
  end
end

class ParkingGarageManager
  attr_reader :garage, :active_tickets

  def initialize(small_spots, medium_spots, large_spots)
    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(plate, size)
    message = @garage.admit_car(plate, size)
    unless message.start_with?('car with license plate no. ') && message.include?(' is parked at ')
      return { success: false, message: message }
    end

    ticket = ParkingTicket.new(plate, size)
    @active_tickets[ticket.license_plate] = ticket
    { success: true, message: message, ticket: ticket }
  end

  def exit_car(plate)
    key = plate.nil? ? nil : plate.to_s
    ticket = @active_tickets[key]
    return { success: false, message: 'Car not found' } unless ticket

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(key)
    expected = "car with license plate no. #{key} exited"
    return { success: false, message: message } unless message == expected

    @active_tickets.delete(key)
    { success: true, message: message, fee: fee, duration_hours: duration }
  end

  def garage_status
    {
      small_available: @garage.small,
      medium_available: @garage.medium,
      large_available: @garage.large,
      total_occupied: @garage.parking_spots.values.sum(&:size),
      total_available: @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(plate)
    return nil if plate.nil?

    @active_tickets[plate.to_s]
  end
end