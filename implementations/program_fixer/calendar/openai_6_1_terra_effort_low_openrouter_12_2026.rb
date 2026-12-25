require "date"

class Calendar
  MONTH_NAMES = %w[
    January February March April May June
    July August September October November December
  ].freeze

  WEEKDAY_NAMES = %w[
    Sunday Monday Tuesday Wednesday Thursday Friday Saturday
  ].freeze

  attr_reader :year

  def initialize(year)
    @year = year.is_a?(Integer) && year.positive? ? year : 1
  end

  def is_leap_year?
    Date.gregorian_leap?(@year)
  end

  def days_in_month(month)
    return nil unless valid_month?(month)

    [31, is_leap_year? ? 29 : 28, 31, 30, 31, 30,
     31, 31, 30, 31, 30, 31][month - 1]
  end

  def day_of_week(month, day)
    return nil unless is_valid_date?(month, day)

    Date.new(@year, month, day, Date::GREGORIAN).wday
  end

  def get_month_name(month)
    return nil unless valid_month?(month)

    MONTH_NAMES[month - 1]
  end

  def format_date(month, day)
    return nil unless is_valid_date?(month, day)

    format("%04d-%02d-%02d", @year, month, day)
  end

  def get_days_until_date(month, day)
    return nil unless is_valid_date?(month, day)

    (Date.new(@year, month, day, Date::GREGORIAN) -
      Date.new(@year, 1, 1, Date::GREGORIAN)).to_i
  end

  def is_valid_date?(month, day)
    return false unless valid_month?(month) && day.is_a?(Integer)

    day >= 1 && day <= days_in_month(month)
  end

  def get_weekdays_in_month(month)
    days = days_in_month(month)
    return [] unless days

    (1..days).map { |day| WEEKDAY_NAMES[day_of_week(month, day)] }
  end

  def count_occurrences_of_day(month, target_day)
    days = days_in_month(month)
    return 0 unless days && target_day.is_a?(Integer) && (0..6).cover?(target_day)

    (1..days).count { |day| day_of_week(month, day) == target_day }
  end

  private

  def valid_month?(month)
    month.is_a?(Integer) && (1..12).cover?(month)
  end
end