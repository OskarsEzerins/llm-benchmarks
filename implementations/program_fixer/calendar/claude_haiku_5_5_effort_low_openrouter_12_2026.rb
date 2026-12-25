require 'date'

class Calendar
  MONTH_NAMES = %w[January February March April May June July August September October November December].freeze
  DAY_NAMES = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze
  DAYS_IN_MONTH = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze

  attr_reader :year

  def initialize(year)
    @year = (year.is_a?(Integer) && year > 0) ? year : nil
  end

  def is_leap_year?
    return false unless @year
    (@year % 4 == 0 && @year % 100 != 0) || @year % 400 == 0
  end

  def days_in_month(month)
    return nil unless valid_month?(month)
    return 29 if month == 2 && is_leap_year?
    DAYS_IN_MONTH[month - 1]
  end

  def day_of_week(month, day)
    return nil unless is_valid_date?(month, day)
    Date.new(@year, month, day).wday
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
    total = (1...month).sum { |m| days_in_month(m) }
    total + day - 1
  end

  def is_valid_date?(month, day)
    return false unless @year
    return false unless valid_month?(month)
    return false unless day.is_a?(Integer)
    day >= 1 && day <= days_in_month(month)
  end

  def get_weekdays_in_month(month)
    return [] unless valid_month?(month)
    (1..days_in_month(month)).map do |d|
      DAY_NAMES[Date.new(@year, month, d).wday]
    end
  end

  def count_occurrences_of_day(month, day_of_week)
    return 0 unless valid_month?(month)
    return 0 unless day_of_week.is_a?(Integer) && day_of_week.between?(0, 6)
    (1..days_in_month(month)).count do |d|
      Date.new(@year, month, d).wday == day_of_week
    end
  end

  private

  def valid_month?(month)
    month.is_a?(Integer) && month >= 1 && month <= 12
  end
end