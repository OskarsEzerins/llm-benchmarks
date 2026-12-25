require 'date'

class Calendar
  MONTH_NAMES = %w[
    January February March April May June
    July August September October November December
  ].freeze

  DAY_NAMES = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze

  DAYS_IN_MONTH = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze

  attr_reader :year

  # Invalid years (nil, negative, non-numeric) fall back to 0 so that
  # year is always an Integer.
  def initialize(year)
    parsed = Integer(year, exception: false)
    @year = parsed && parsed.positive? ? parsed : 0
  end

  def is_leap_year?
    (year % 4).zero? && ((year % 100).nonzero? || (year % 400).zero?) ? true : false
  end

  # Returns 0 for an invalid month.
  def days_in_month(month)
    return 0 unless valid_month?(month)
    return 29 if month == 2 && is_leap_year?

    DAYS_IN_MONTH[month - 1]
  end

  # Returns 0 (Sunday) through 6 (Saturday), or nil for an invalid date.
  def day_of_week(month, day)
    return nil unless is_valid_date?(month, day)

    Date.new(year, month, day, Date::GREGORIAN).wday
  end

  # Returns nil for an invalid month.
  def get_month_name(month)
    return nil unless valid_month?(month)

    MONTH_NAMES[month - 1]
  end

  # Returns "YYYY-MM-DD", or nil for an invalid date.
  def format_date(month, day)
    return nil unless is_valid_date?(month, day)

    format('%04d-%02d-%02d', year, month, day)
  end

  # Returns the number of days from January 1st, or nil for an invalid date.
  def get_days_until_date(month, day)
    return nil unless is_valid_date?(month, day)

    (1...month).sum { |m| days_in_month(m) } + day - 1
  end

  def is_valid_date?(month, day)
    return false unless valid_month?(month)
    return false unless day.is_a?(Integer)

    day.between?(1, days_in_month(month))
  end

  # Returns the weekday name of each day in the month, in order.
  # Returns an empty array for an invalid month.
  def get_weekdays_in_month(month)
    (1..days_in_month(month)).map { |d| DAY_NAMES[day_of_week(month, d)] }
  end

  # Returns 0 for an invalid month or day of week.
  def count_occurrences_of_day(month, target_day)
    (1..days_in_month(month)).count { |d| day_of_week(month, d) == target_day }
  end

  private

  def valid_month?(month)
    month.is_a?(Integer) && month.between?(1, 12)
  end
end