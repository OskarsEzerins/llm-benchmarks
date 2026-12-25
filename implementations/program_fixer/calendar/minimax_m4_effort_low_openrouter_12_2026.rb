require 'date'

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
    @year = year.is_a?(Integer) && year >= 0 ? year : Date.today.year
  end

  def is_leap_year?
    (@year % 400).zero? ||
      (!(@year % 100).zero? && (@year % 4).zero?)
  end

  def days_in_month(month)
    return nil unless valid_month?(month)

    return 29 if month == 2 && is_leap_year?

    [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1]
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

    format('%04d-%02d-%02d', @year, month, day)
  end

  def get_days_until_date(month, day)
    return nil unless is_valid_date?(month, day)

    start_date = Date.new(@year, 1, 1, Date::GREGORIAN)
    target_date = Date.new(@year, month, day, Date::GREGORIAN)
    (target_date - start_date).to_i
  end

  def is_valid_date?(month, day)
    return false unless month.is_a?(Integer) && day.is_a?(Integer)
    return false unless valid_month?(month)
    return false unless day.between?(1, days_in_month(month))

    true
  end

  def get_weekdays_in_month(month)
    return [] unless valid_month?(month)

    (1..days_in_month(month)).map do |day|
      WEEKDAY_NAMES[day_of_week(month, day)]
    end
  end

  def count_occurrences_of_day(month, target_day)
    return 0 unless valid_month?(month)
    return 0 unless target_day.is_a?(Integer) && target_day.between?(0, 6)

    (1..days_in_month(month)).count do |day|
      day_of_week(month, day) == target_day
    end
  end

  private

  def valid_month?(month)
    month.is_a?(Integer) && month.between?(1, 12)
  end
end