class Calendar
  DEFAULT_YEAR = 0 # Used when the given year is nil, negative or non-numeric

  MONTH_NAMES = %w[
    January February March April May June
    July August September October November December
  ].freeze

  DAY_NAMES = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze

  DAYS_IN_MONTHS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze

  # Month offsets for Sakamoto's day-of-week algorithm
  MONTH_OFFSETS = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4].freeze

  attr_reader :year

  def initialize(year)
    @year = normalize_year(year)
  end

  def is_leap_year?
    (year % 4).zero? && ((year % 100).nonzero? || (year % 400).zero?) ? true : false
  end

  # Returns 0 for an invalid month
  def days_in_month(month)
    return 0 unless valid_month?(month)
    return 29 if month == 2 && is_leap_year?

    DAYS_IN_MONTHS[month - 1]
  end

  # 0 = Sunday, 6 = Saturday; returns nil for an invalid date
  def day_of_week(month, day)
    return nil unless is_valid_date?(month, day)

    y = month < 3 ? year - 1 : year
    (y + y / 4 - y / 100 + y / 400 + MONTH_OFFSETS[month - 1] + day) % 7
  end

  # Returns nil for an invalid month
  def get_month_name(month)
    return nil unless valid_month?(month)

    MONTH_NAMES[month - 1]
  end

  # Returns nil for an invalid date
  def format_date(month, day)
    return nil unless is_valid_date?(month, day)

    format('%04d-%02d-%02d', year, month, day)
  end

  # Days from Jan 1st to the given date; returns nil for an invalid date
  def get_days_until_date(month, day)
    return nil unless is_valid_date?(month, day)

    (1...month).sum { |m| days_in_month(m) } + day - 1
  end

  def is_valid_date?(month, day)
    return false unless valid_month?(month) && day.is_a?(Integer)

    day.between?(1, days_in_month(month))
  end

  # Weekday name for each day of the month; returns [] for an invalid month
  def get_weekdays_in_month(month)
    (1..days_in_month(month)).map { |d| DAY_NAMES[day_of_week(month, d)] }
  end

  # Returns 0 for an invalid month or day of week
  def count_occurrences_of_day(month, target_day)
    (1..days_in_month(month)).count { |d| day_of_week(month, d) == target_day }
  end

  private

  def normalize_year(value)
    value = value.strip.to_i if value.is_a?(String) && value.strip.match?(/\A\d+\z/)
    value.is_a?(Integer) && value >= 0 ? value : DEFAULT_YEAR
  end

  def valid_month?(month)
    month.is_a?(Integer) && month.between?(1, 12)
  end
end