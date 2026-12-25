require 'securerandom'

class ParkingGarage
  SIZES = %w[small medium large].freeze

  attr_reader :parking_spots

  def initialize(small, medium, large)
    @capacity = {
      'small'  => [small.to_i, 0].max,
      'medium' => [medium.to_i, 0].max,
      'large'  => [large.to_i, 0].max
    }

    @parking_spots = {
      small_spot:  [],
      medium_spot: [],
      large_spot:  []
    }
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
    plate = license_plate_no.to_s.strip
    size  = car_size.to_s.strip.downcase
    return parking_status if plate.empty? || !SIZES.include?(size) || parked?(plate)

    car = { plate: plate, size: size }

    case size
    when 'small'
      park_first_available(car, %w[small medium large]) || parking_status
    when 'medium'
      park_first_available(car, %w[medium large]) || shuffle_medium(car)
    when 'large'
      park_first_available(car, %w[large]) || shuffle_large(car)
    end
  end

  def exit_car(license_plate_no)
    plate = license_plate_no.to_s.strip

    @parking_spots.each_value do |cars|
      car = cars.find { |c| c[:plate] == plate }
      next unless car

      cars.delete(car)
      return exit_status(plate)
    end

    exit_status
  end

  def shuffle_medium(car)
    return parking_status unless small.positive?

    %w[medium large].each do |type|
      victim = spots(type).find { |c| c[:size] == 'small' }
      next unless victim

      move(victim, type, 'small')
      return park(car, type)
    end

    parking_status
  end

  def shuffle_large(car)
    spots('large').each do |victim|
      target = make_room_for(victim)
      next unless target

      move(victim, 'large', target)
      return park(car, 'large')
    end

    parking_status
  end

  def parking_status(car = nil, space = nil)
    return 'No space available' unless car && space

    "car with license plate no. #{car[:plate]} is parked at #{space}"
  end

  def exit_status(plate = nil)
    plate ? "car with license plate no. #{plate} exited" : 'car not found'
  end

  private

  def spots(type)
    @parking_spots[:"#{type}_spot"]
  end

  def available(type)
    @capacity[type] - spots(type).size
  end

  def parked?(plate)
    @parking_spots.values.any? { |cars| cars.any? { |c| c[:plate] == plate } }
  end

  def park(car, type)
    spots(type) << car
    parking_status(car, type)
  end

  def park_first_available(car, types)
    type = types.find { |t| available(t).positive? }
    type && park(car, type)
  end

  def move(car, from, to)
    spots(from).delete(car)
    spots(to) << car
  end

  def make_room_for(car)
    case car[:size]
    when 'small'
      %w[small medium].find { |type| available(type).positive? }
    when 'medium'
      return 'medium' if medium.positive?

      small_car = spots('medium').find { |c| c[:size] == 'small' }
      return unless small_car && small.positive?

      move(small_car, 'medium', 'small')
      'medium'
    end
  end
end

class ParkingTicket
  VALIDITY_HOURS = 24.0

  attr_reader :id, :entry_time, :car_size, :license_plate

  alias ticket_id id
  alias license license_plate
  alias license_plate_no license_plate

  def initialize(license_plate, car_size, entry_time = Time.now)
    @id            = SecureRandom.uuid
    @license_plate = license_plate.to_s.strip
    @car_size      = car_size.to_s.strip.downcase
    @entry_time    = entry_time || Time.now
  end

  def duration_hours
    (Time.now - entry_time) / 3600.0
  end

  def valid?
    duration_hours <= VALIDITY_HOURS
  end
end

class ParkingFeeCalculator
  GRACE_PERIOD = 0.25

  RATES = {
    'small'  => 2.0,
    'medium' => 3.0,
    'large'  => 5.0
  }.freeze

  MAX_FEE = {
    'small'  => 20.0,
    'medium' => 30.0,
    'large'  => 50.0
  }.freeze

  def calculate_fee(car_size, duration_hours)
    size = car_size.to_s.strip.downcase
    return 0.0 unless RATES.key?(size)
    return 0.0 unless duration_hours.is_a?(Numeric) && duration_hours.real?
    return 0.0 unless duration_hours.to_f.finite?
    return 0.0 if duration_hours <= GRACE_PERIOD

    [duration_hours.ceil * RATES[size], MAX_FEE[size]].min.to_f
  end
end

class ParkingGarageManager
  def initialize(small_spots, medium_spots, large_spots)
    @garage         = ParkingGarage.new(small_spots, medium_spots, large_spots)
    @fee_calculator = ParkingFeeCalculator.new
    @active_tickets = {}
  end

  def admit_car(license_plate_no, car_size)
    plate   = license_plate_no.to_s.strip
    message = @garage.admit_car(plate, car_size)
    return { success: false, message: message } if message == @garage.parking_status

    ticket = ParkingTicket.new(plate, car_size)
    @active_tickets[plate] = ticket
    { success: true, message: message, ticket: ticket }
  end

  def exit_car(license_plate_no)
    plate  = license_plate_no.to_s.strip
    ticket = @active_tickets[plate]
    return { success: false, message: @garage.exit_status } unless ticket

    duration = ticket.duration_hours
    fee      = @fee_calculator.calculate_fee(ticket.car_size, duration)
    message  = @garage.exit_car(plate)
    @active_tickets.delete(plate)

    { success: true, message: message, fee: fee, duration_hours: duration }
  end

  def garage_status
    {
      small_available:  @garage.small,
      medium_available: @garage.medium,
      large_available:  @garage.large,
      total_occupied:   @garage.parking_spots.values.sum(&:size),
      total_available:  @garage.small + @garage.medium + @garage.large
    }
  end

  def find_ticket(license_plate_no)
    @active_tickets[license_plate_no.to_s.strip]
  end
end