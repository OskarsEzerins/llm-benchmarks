require 'date'

class Calendar
  MONTH_NAMES = %w[
    January February March April May June
    July August September October November December
  ].freeze

  DAY_NAMES = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze

  DAYS_IN_MONTH = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze

  attr_reader :year

  # Invalid years (nil, non-Integer, zero or negative) fall back to the current year
  def initialize(year)
    @year = year.is_a?(Integer) && year.positive? ? year : Date.today.year
  end

  def is_leap_year?
    (year % 4).zero? && ((year % 100).nonzero? || (year % 400).zero?)
  end

  def days_in_month(month)
    return 0 unless valid_month?(month)
    return 29 if month == 2 && is_leap_year?

    DAYS_IN_MONTH[month - 1]
  end

  def day_of_week(month, day)
    return nil unless is_valid_date?(month, day)

    Date.new(year, month, day, Date::GREGORIAN).wday
  end

  def get_month_name(month)
    return nil unless valid_month?(month)

    MONTH_NAMES[month - 1]
  end

  def format_date(month, day)
    return nil unless is_valid_date?(month, day)

    Kernel.format('%04d-%02d-%02d', year, month, day)
  end

  def get_days_until_date(month, day)
    return nil unless is_valid_date?(month, day)

    (1...month).sum { |m| days_in_month(m) } + day - 1
  end

  def is_valid_date?(month, day)
    valid_month?(month) && day.is_a?(Integer) && day.between?(1, days_in_month(month))
  end

  def get_weekdays_in_month(month)
    (1..days_in_month(month)).map { |day| DAY_NAMES[day_of_week(month, day)] }
  end

  def count_occurrences_of_day(month, target_day)
    (1..days_in_month(month)).count { |day| day_of_week(month, day) == target_day }
  end

  private

  def valid_month?(month)
    month.is_a?(Integer) && month.between?(1, 12)
  end
end