require 'securerandom'

class ParkingGarage
  VALID_SIZES = %w[small medium large].freeze
  SPOT_NAMES = { tiny_spot: 'small', mid_spot: 'medium', grande_spot: 'large' }.freeze
  NO_SPACE = 'No space available'.freeze

  attr_reader :parking_spots, :small, :medium, :large

  def self.normalize_plate(plate)
    value = plate.to_s.scrub.strip
    value.empty? ? nil : value
  end

  def self.normalize_size(size)
    value = size.to_s.scrub.strip.downcase
    VALID_SIZES.include?(value) ? value : nil
  end

  def initialize(small, medium, large)
    @small = [small.to_i, 0].max
    @medium = [medium.to_i, 0].max
    @large = [large.to_i, 0].max
    @parking_spots = { tiny_spot: [], mid_spot: [], grande_spot: [] }
  end

  def admit_car(license_plate_no, car_size)
    plate = self.class.normalize_plate(license_plate_no)
    size = self.class.normalize_size(car_size)
    return NO_SPACE unless plate && size
    return "car with license plate no. #{plate} is already in the garage" if parked?(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      if @small > 0
        park(car, :tiny_spot)
      elsif @medium > 0
        park(car, :mid_spot)
      elsif @large > 0
        park(car, :grande_spot)
      else
        NO_SPACE
      end
    when 'medium'
      if @medium > 0
        park(car, :mid_spot)
      elsif @large > 0
        park(car, :grande_spot)
      else
        shuffle_medium(car)
      end
    when 'large'
      @large > 0 ? park(car, :grande_spot) : shuffle_large(car)
    end
  end

  def exit_car(license_plate_no)
    plate = self.class.normalize_plate(license_plate_no)
    return exit_status unless plate

    @parking_spots.each do |spot, cars|
      car = cars.find { |c| c[:plate] == plate }
      next unless car

      cars.delete(car)
      adjust(spot, 1)
      return exit_status(plate)
    end

    exit_status(plate, false)
  end

  def shuffle_medium(car)
    return NO_SPACE unless @small > 0

    [:mid_spot, :grande_spot].each do |spot|
      victim = find_by_size(spot, 'small')
      next unless victim

      move(victim, spot, :tiny_spot)
      return park(car, spot)
    end

    NO_SPACE
  end

  def shuffle_large(car)
    medium_car = find_by_size(:grande_spot, 'medium')

    if medium_car
      small_in_mid = find_by_size(:mid_spot, 'small')
      move(small_in_mid, :mid_spot, :tiny_spot) if @medium.zero? && @small > 0 && small_in_mid

      if @medium > 0
        move(medium_car, :grande_spot, :mid_spot)
        return park(car, :grande_spot)
      end
    end

    small_car = find_by_size(:grande_spot, 'small')
    if small_car && (@small > 0 || @medium > 0)
      move(small_car, :grande_spot, @small > 0 ? :tiny_spot : :mid_spot)
      return park(car, :grande_spot)
    end

    NO_SPACE
  end

  def parking_status(car = nil, space = nil)
    return NO_SPACE unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil, found = true)
    return 'car not found' unless plate

    "car with license plate no. #{plate} #{found ? 'exited' : 'not found'}"
  end

  private

  def parked?(plate)
    @parking_spots.values.any? { |cars| cars.any? { |c| c[:plate] == plate } }
  end

  def find_by_size(spot, size)
    @parking_spots[spot].find { |c| c[:size] == size }
  end

  def park(car, spot)
    @parking_spots[spot] << car
    adjust(spot, -1)
    parking_status(car, SPOT_NAMES[spot])
  end

  def move(car, from, to)
    @parking_spots[from].delete(car)
    adjust(from, 1)
    @parking_spots[to] << car
    adjust(to, -1)
  end

  def adjust(spot, amount)
    case spot
    when :tiny_spot then @small += amount
    when :mid_spot then @medium += amount
    when :grande_spot then @large += amount
    end
  end
end

class ParkingTicket
  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id = generate_ticket_id
    @license_plate = license_plate.to_s.scrub.strip
    @car_size = car_size.to_s.scrub.strip.downcase
    @entry_time = entry_time.is_a?(Time) ? entry_time : Time.now
  end

  alias license license_plate
  alias license_plate_no license_plate

  def duration_hours
    [(Time.now - entry_time) / 3600.0, 0.0].max
  end

  def valid?
    duration_hours <= 24.0
  end

  private

  def generate_ticket_id
    SecureRandom.uuid
  end
end

class ParkingFeeCalculator
  RATES = { 'small' => 2.0, 'medium' => 3.0, 'large' => 5.0 }.freeze
  MAX_FEE = { 'small' => 20.0, 'medium' => 30.0, 'large' => 50.0 }.freeze
  GRACE_PERIOD = 0.25

  def calculate_fee(car_size, duration_hours)
    size = ParkingGarage.normalize_size(car_size)
    return 0.0 unless size && duration_hours.is_a?(Numeric) && duration_hours.real?
    return 0.0 unless duration_hours.to_f.finite?

    # Ignore sub-second timing drift so an exact 2-hour stay is not billed as 3
    hours = duration_hours.to_f.round(4)
    return 0.0 if hours <= GRACE_PERIOD

    [hours.ceil * RATES[size], MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @tickets = {}
  end

  def admit_car(license_plate_no, car_size)
    plate = ParkingGarage.normalize_plate(license_plate_no)
    size = ParkingGarage.normalize_size(car_size)
    message = @garage.admit_car(plate, size)

    return { success: false, message: message } unless plate && size && message.include?(' is parked at ')

    ticket = ParkingTicket.new(plate, size)
    @tickets[plate] = ticket
    { success: true, message: message, ticket: ticket }
  end

  def exit_car(license_plate_no)
    plate = ParkingGarage.normalize_plate(license_plate_no)
    ticket = find_ticket(plate)
    return { success: false, message: @garage.exit_status(plate, false), fee: 0.0, duration_hours: 0.0 } unless ticket

    duration = ticket.duration_hours
    fee = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message = @garage.exit_car(plate)
    @tickets.delete(plate)

    { success: true, message: message, fee: fee, duration_hours: duration }
  end

  def garage_status
    {
      small_available: @garage.small,
      medium_available: @garage.medium,
      large_available: @garage.large,
      total_occupied: @tickets.size,
      total_available: @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(license_plate_no)
    @tickets[ParkingGarage.normalize_plate(license_plate_no)]
  end
end