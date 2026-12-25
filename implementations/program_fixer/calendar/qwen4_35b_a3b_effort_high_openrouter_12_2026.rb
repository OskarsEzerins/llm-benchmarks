require 'date'

class Calendar
  MONTH_COUNT   = 12
  MONTH_NAMES   = %w[January February March April May June July August
                     September October November December].freeze
  DAY_NAMES     = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze
  COMMON_DAYS   = [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze
  FALLBACK_YEAR = Time.now.year

  attr_reader :year

  def initialize(year)
    parsed = coerce_integer(year)
    @year = (parsed.nil? || parsed < 1) ? FALLBACK_YEAR : parsed
  end

  # ------------------------------------------------------------------
  # Leap year / basic date info
  # ------------------------------------------------------------------
  def is_leap_year?
    return false unless @year.is_a?(Integer)
    ((@year % 4).zero? && !(@year % 100).zero?) || (@year % 400).zero?
  end

  def days_in_month(month)
    m = normalized_month(month)
    return 0 if m.nil?
    return 29 if m == 2 && is_leap_year?
    COMMON_DAYS[m]
  end

  def day_of_week(month, day)
    return nil unless valid_date?(month, day)
    Date.new(@year, normalized_month(month), coerce_integer(day)).wday
  rescue StandardError
    nil
  end

  def get_month_name(month)
    m = normalized_month(month)
    return nil if m.nil?
    MONTH_NAMES[m - 1]
  end

  # ------------------------------------------------------------------
  # Calendar display
  # ------------------------------------------------------------------
  def format_date(month, day)
    return nil unless valid_date?(month, day)
    format('%04d-%02d-%02d', @year, normalized_month(month), coerce_integer(day))
  end

  def get_days_until_date(month, day)
    return nil unless valid_date?(month, day)
    m = normalized_month(month)
    d = coerce_integer(day)
    total = 0
    (1...m).each { |prev| total += days_in_month(prev) }
    total + d - 1
  end

  def is_valid_date?(month, day)
    valid_date?(month, day)
  end

  # ------------------------------------------------------------------
  # Month analysis
  # ------------------------------------------------------------------
  def get_weekdays_in_month(month)
    weekdays = []
    return weekdays unless valid_month?(month)
    m = normalized_month(month)
    (1..days_in_month(m)).each do |d|
      dow = day_of_week(m, d)
      weekdays << DAY_NAMES[dow] unless dow.nil?
    end
    weekdays
  end

  def count_occurrences_of_day(month, day_of_week_index)
    return 0 unless valid_month?(month)
    target = coerce_integer(day_of_week_index)
    return 0 if target.nil? || target < 0 || target > 6
    count = 0
    m = normalized_month(month)
    (1..days_in_month(m)).each do |d|
      count += 1 if day_of_week(m, d) == target
    end
    count
  end

  private

  def coerce_integer(value)
    return value if value.is_a?(Integer)
    return nil if value.nil?
    text = value.to_s.strip
    return nil unless text.match?(/\A[+-]?\d+\z/)
    text.to_i
  rescue StandardError
    nil
  end

  def valid_month?(month)
    m = normalized_month(month)
    !m.nil?
  end

  def normalized_month(month)
    m = coerce_integer(month)
    return nil if m.nil? || m < 1 || m > MONTH_COUNT
    m
  end

  def valid_day?(month, day)
    m = normalized_month(month)
    return false if m.nil?
    d = coerce_integer(day)
    return false if d.nil? || d < 1
    d <= days_in_month(m)
  end

  def valid_date?(month, day)
    return false unless valid_month?(month)
    valid_day?(month, day)
  end
end