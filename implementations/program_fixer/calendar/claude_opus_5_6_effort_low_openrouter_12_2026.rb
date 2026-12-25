class Calendar
  MONTH_NAMES = %w[
    January February March April May June
    July August September October November December
  ].freeze

  DAY_NAMES = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze

  DAYS_IN_MONTH = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze

  # Month offsets for Sakamoto's day-of-week algorithm
  MONTH_OFFSETS = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4].freeze

  attr_reader :year

  # Invalid years (nil, negative, non-Integer) fall back to 0
  def initialize(year)
    @year = year.is_a?(Integer) && year.positive? ? year : 0
  end

  def is_leap_year?
    (year % 4).zero? && (!(year % 100).zero? || (year % 400).zero?)
  end

  # Returns 0 for an invalid month
  def days_in_month(month)
    return 0 unless valid_month?(month)
    return 29 if month == 2 && is_leap_year?

    DAYS_IN_MONTH[month - 1]
  end

  # Returns 0 (Sunday) through 6 (Saturday), or nil for an invalid date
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

  # Days elapsed from Jan 1st to the date (Jan 1st => 0), or nil for an invalid date
  def get_days_until_date(month, day)
    return nil unless is_valid_date?(month, day)

    (1...month).sum { |m| days_in_month(m) } + day - 1
  end

  def is_valid_date?(month, day)
    return false unless valid_month?(month) && day.is_a?(Integer)

    day.between?(1, days_in_month(month))
  end

  # Returns the weekday name for each day of the month, or [] for an invalid month
  def get_weekdays_in_month(month)
    (1..days_in_month(month)).map { |d| DAY_NAMES[day_of_week(month, d)] }
  end

  # Returns 0 for an invalid month or day of week
  def count_occurrences_of_day(month, target_day)
    (1..days_in_month(month)).count { |d| day_of_week(month, d) == target_day }
  end

  private

  def valid_month?(month)
    month.is_a?(Integer) && month.between?(1, 12)
  end
end