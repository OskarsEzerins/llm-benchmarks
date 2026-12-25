require 'securerandom'
require 'time'

# ---------------------------------------------------------------------------
# Shared helpers / input validation
# ---------------------------------------------------------------------------
module ParkingUtils
  VALID_SIZES = %w[small medium large].freeze

  module_function

  # Accepts ANY type (String, Symbol, Integer, nil, ...) and returns a clean
  # String or nil when the value cannot represent a license plate.
  def normalize_plate(value)
    return nil if value.nil?
    text = value.to_s.strip
    text.empty? ? nil : text
  end

  # Always returns a lower-case String ('small' | 'medium' | 'large') or nil.
  def normalize_size(value)
    return nil if value.nil?
    text = value.to_s.strip.downcase
    VALID_SIZES.include?(text) ? text : nil
  end

  # Never raises: numbers, numeric strings, junk objects -> sane Integer >= 0
  def positive_integer(value)
    return 0 if value.nil?

    raw =
      case value
      when Numeric then value.to_f
      when String  then value.scan(/-?\d+/).first.to_f
      else 0.0
      end

    raw = raw.to_f
    return 0 unless raw.finite?

    whole = raw.to_i
    whole.negative? ? 0 : whole
  end

  # Never raises: numeric, numeric strings, junk -> Float >= 0 or nil
  def safe_number(value)
    return nil if value.nil?
    return nil if value.is_a?(Numeric) && (!value.finite?)

    float =
      case value
      when Numeric then value.to_f
      when String
        match = value.scan(/-?\d+(?:\.\d+)?/).first
        match ? match.to_f : nil
      else nil
      end

    return nil if float.nil?
    return nil unless float.finite?

    float.negative? ? 0.0 : float
  end
end

# ---------------------------------------------------------------------------
# Parking lot itself: allocation + shuffling
# ---------------------------------------------------------------------------
class ParkingGarage
  VALID_SIZES    = ParkingUtils::VALID_SIZES
  SPOT_TYPES     = %i[small medium large].freeze
  NO_SPACE       = 'No space available'.freeze
  INVALID_PLATE  = 'Invalid license plate'.freeze
  INVALID_SIZE   = 'Invalid car size'.freeze

  # Preference order in which a given car size may use the different spots.
  ALLOWED_SPOTS = {
    'small'  => %i[small medium large],
    'medium' => %i[medium large],
    'large'  => %i[large]
  }.freeze

  attr_reader :parking_spots, :capacity

  def initialize(small = 0, medium = 0, large = 0)
    @capacity = {
      small:  ParkingUtils.positive_integer(small),
      medium: ParkingUtils.positive_integer(medium),
      large:  ParkingUtils.positive_integer(large)
    }
    @parking_spots = { small: [], medium: [], large: [] }
  end

  # ---- availability ---------------------------------------------------------

  def small
    available(:small)
  end

  def medium
    available(:medium)
  end

  def large
    available(:large)
  end

  alias_method :small_available,  :small
  alias_method :medium_available, :medium
  alias_method :large_available,  :large

  def available(size)
    key = size_key(size)
    return 0 if key.nil?

    remaining = @capacity[key] - @parking_spots[key].length
    remaining.negative? ? 0 : remaining
  end

  def total_capacity
    @capacity.values.sum
  end

  def total_available
    SPOT_TYPES.sum { |type| available(type) }
  end
  alias_method :spots_available, :total_available

  def total_occupied
    SPOT_TYPES.sum { |type| @parking_spots[type].length }
  end
  alias_method :occupied_spots, :total_occupied

  def occupied_by(size)
    key = size_key(size)
    key.nil? ? 0 : @parking_spots[key].length
  end

  # ---- admission ------------------------------------------------------------

  def admit_car(license_plate_no, car_size)
    plate = ParkingUtils.normalize_plate(license_plate_no)
    return INVALID_PLATE if plate.nil?

    size = ParkingUtils.normalize_size(car_size)
    return INVALID_SIZE if size.nil?

    free_spot = ALLOWED_SPOTS[size].find { |type| available(type).positive? }

    if free_spot
      park(plate, size, free_spot)
    elsif size == 'medium'
      shuffle_medium(plate)
    elsif size == 'large'
      shuffle_large(plate)
    else
      NO_SPACE
    end
  end

  # ---- exit -----------------------------------------------------------------

  def exit_car(license_plate_no)
    plate = ParkingUtils.normalize_plate(license_plate_no)
    return INVALID_PLATE if plate.nil?

    SPOT_TYPES.each do |type|
      record = @parking_spots[type].find { |car| car[:plate] == plate }
      next if record.nil?

      @parking_spots[type].delete(record)
      return "car with license plate no. #{plate} exited"
    end

    "car with license plate no. #{plate} not found"
  end

  def find_car(license_plate_no)
    plate = ParkingUtils.normalize_plate(license_plate_no)
    return nil if plate.nil?

    SPOT_TYPES.each do |type|
      record = @parking_spots[type].find { |car| car[:plate] == plate }
      return record.merge(spot: type) if record
    end
    nil
  end

  def parked? (license_plate_no)
    !find_car(license_plate_no).nil?
  end

  def cars(size = nil)
    key = size.nil? ? nil : size_key(size)
    if key.nil?
      SPOT_TYPES.flat_map { |type| @parking_spots[type].map { |c| c.merge(spot: type) } }
    else
      @parking_spots[key].map { |c| c.merge(spot: key) }
    end
  end

  # ---- smart parking (shuffling) -------------------------------------------

  # A medium car may occupy a large spot reserved for a SMALL car, bumping it
  # into a free small spot.
  def shuffle_medium(plate)
    return NO_SPACE unless available(:small).positive?

    index = @parking_spots[:large].index { |car| car[:size] == 'small' }
    return NO_SPACE if index.nil?

    bumped = @parking_spots[:large].delete_at(index)
    @parking_spots[:small] << bumped
    park(plate, 'medium', :large)
  end

  # A large car may only use large spots: move a MEDIUM car out of a large
  # spot into a free medium spot.
  def shuffle_large(plate)
    return NO_SPACE unless available(:medium).positive?

    index = @parking_spots[:large].index { |car| car[:size] == 'medium' }
    return NO_SPACE if index.nil?

    bumped = @parking_spots[:large].delete_at(index)
    @parking_spots[:medium] << bumped
    park(plate, 'large', :large)
  end

  def reset!
    SPOT_TYPES.each { |type| @parking_spots[type].clear }
    self
  end

  private

  def park(plate, size, spot)
    @parking_spots[spot] << { plate: plate, size: size }
    "car with license plate no. #{plate} is parked at #{spot}"
  end

  def size_key(size)
    normalized = ParkingUtils.normalize_size(size)
    normalized && normalized.to_sym
  end
end

# ---------------------------------------------------------------------------
# Ticket management
# ---------------------------------------------------------------------------
class ParkingTicket
  EXPIRY_HOURS = 24.0

  attr_reader :id, :license_plate, :car_size, :entry_time

  def initialize(license_plate, car_size, entry_time = nil)
    @license_plate = ParkingUtils.normalize_plate(license_plate)
    @car_size = ParkingUtils.normalize_size(car_size) ||
                (car_size.nil? ? nil : car_size.to_s)
    @entry_time = resolve_time(entry_time)
    @id         = generate_ticket_id
  end

  alias_method :ticket_id, :id
  alias_method :plate, :license_plate

  # Duration expressed in HOURS (never negative).
  def duration_hours
    return 0.0 if entry_time.nil?

    elapsed = Time.now - entry_time
    elapsed.negative? ? 0.0 : (elapsed / 3600.0)
  end
  alias_method :hours_parked, :duration_hours

  def expired?
    duration_hours >= EXPIRY_HOURS
  end

  def valid?
    !entry_time.nil? && duration_hours < EXPIRY_HOURS
  end

  def to_s
    "Ticket #{@id} | plate: #{license_plate} | size: #{car_size} | entered: #{entry_time}"
  end

  private

  def generate_ticket_id
    "TK-#{SecureRandom.hex(6).upcase}"
  end

  def resolve_time(value)
    return Time.now if value.nil?
    return value if value.is_a?(Time)
    return value.to_time if value.respond_to?(:to_time)

    parsed = Time.parse(value.to_s) rescue Time.now
    parsed
  end
end

# ---------------------------------------------------------------------------
# Fee calculation
# ---------------------------------------------------------------------------
class ParkingFeeCalculator
  RATES              = { 'small' => 2.0, 'medium' => 3.0, 'large' => 5.0 }.freeze
  MAX_FEE            = { 'small' => 20.0, 'medium' => 30.0, 'large' => 50.0 }.freeze
  GRACE_PERIOD_HOURS = 0.25

  def rate_for(car_size)
    RATES[ParkingUtils.normalize_size(car_size)]
  end

  def max_fee_for(car_size)
    MAX_FEE[ParkingUtils.normalize_size(car_size)]
  end

  # Always returns a Float. Bad input -> 0.0 (never raises).
  def calculate_fee(car_size, duration_hours)
    size = ParkingUtils.normalize_size(car_size)
    return 0.0 if size.nil? || MAX_FEE[size].nil?

    hours = ParkingUtils.safe_number(duration_hours)
    return 0.0 if hours.nil?

    billable = hours - GRACE_PERIOD_HOURS
    return 0.0 if billable <= 0.0

    charged_hours = billable.ceil
    total = charged_hours * RATES[size]
    cap   = MAX_FEE[size]
    total = cap if total > cap
    total.to_f
  end
  alias_method :fee_for, :calculate_fee
end

# ---------------------------------------------------------------------------
# Unified API
# ---------------------------------------------------------------------------
class ParkingGarageManager
  attr_reader :garage, :fee_calculator, :tickets, :capacity

  def initialize(small = 0, medium = 0, large = 0, **options)
    @capacity = {
      small:  pick_option(options, %i[small small_spots], small),
      medium: pick_option(options, %i[medium medium_spots], medium),
      large:  pick_option(options, %i[large large_spots], large)
    }

    @garage          = ParkingGarage.new(@capacity[:small], @capacity[:medium], @capacity[:large])
    @fee_calculator  = ParkingFeeCalculator.new
    @tickets         = {}
  end

  # ---- admission ------------------------------------------------------------

  def admit_car(license_plate, car_size)
    plate = ParkingUtils.normalize_plate(license_plate)
    return failure('Invalid license plate') if plate.nil?

    size = ParkingUtils.normalize_size(car_size)
    return failure('Invalid car size') if size.nil?

    result = @garage.admit_car(plate, size).to_s
    return failure(result) unless result.include?('is parked at')

    ticket = ParkingTicket.new(plate, size)
    @tickets[plate] = ticket

    { success: true, message: result, ticket: ticket }
  end
  alias_method :park_car, :admit_car

  # ---- exit -----------------------------------------------------------------

  def exit_car(license_plate)
    plate = ParkingUtils.normalize_plate(license_plate)
    return failure('Invalid license plate', fee: 0.0, duration_hours: 0.0) if plate.nil?

    ticket   = @tickets.delete(plate)
    result   = @garage.exit_car(plate).to_s
    not_found = result.include?('not found')

    if ticket
      duration = ticket.duration_hours.to_f
      fee      = @fee_calculator.calculate_fee(ticket.car_size, duration).to_f
    else
      duration = 0.0
      fee      = 0.0
    end

    {
      success: !not_found,
      message: result,
      fee: fee,
      duration_hours: duration
    }
  end
  alias_method :remove_car, :exit_car

  # ---- reporting ------------------------------------------------------------

  def garage_status
    {
      small_available:  @garage.available(:small),
      medium_available: @garage.available(:medium),
      large_available:  @garage.available(:large),
      total_available:  @garage.total_available,
      total_occupied:   @garage.total_occupied,
      total_capacity:   @garage.total_capacity,
      occupancy_rate:   occupancy_rate,
      active_tickets:   @tickets.size
    }
  end
  alias_method :status, :garage_status

  def find_ticket(license_plate)
    plate = ParkingUtils.normalize_plate(license_plate)
    plate.nil? ? nil : @tickets[plate]
  end

  def ticket_for(license_plate)
    find_ticket(license_plate)
  end

  def ticket_count
    @tickets.size
  end
  alias_method :active_ticket_count, :ticket_count

  def active_tickets
    @tickets.dup
  end

  def has_active_ticket?(license_plate)
    !find_ticket(license_plate).nil?
  end

  def revoke_ticket(license_plate)
    plate = ParkingUtils.normalize_plate(license_plate)
    plate.nil? ? nil : @tickets.delete(plate)
  end

  def clear!
    @tickets.clear
    @garage.reset!
    self
  end

  private

  def occupancy_rate
    total = @garage.total_capacity
    return 0.0 if total.zero?

    (@garage.total_occupied.to_f / total).round(4)
  end

  def pick_option(options, keys, positional)
    keys.each do |key|
      value = options[key]
      return value unless value.nil?
    end
    positional
  end

  def failure(message, fee: 0.0, duration_hours: 0.0)
    {
      success: false,
      message: message.to_s,
      ticket: nil,
      fee: fee.to_f,
      duration_hours: duration_hours.to_f
    }
  end
end