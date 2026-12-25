require 'date'

class Calendar
  attr_reader :year

  def initialize(year)
    @year = year.is_a?(Integer) && year.positive? ? year : 1
  end

  def is_leap_year?
    Date.gregorian_leap?(@year)
  end

  def days_in_month(month)
    return 0 unless valid_month?(month)

    gregorian_date(month, -1).day
  end

  def day_of_week(month, day)
    return -1 unless is_valid_date?(month, day)

    gregorian_date(month, day).wday
  end

  def get_month_name(month)
    return '' unless valid_month?(month)

    Date::MONTHNAMES[month]
  end

  def format_date(month, day)
    return '' unless is_valid_date?(month, day)

    format('%04d-%02d-%02d', @year, month, day)
  end

  def get_days_until_date(month, day)
    return -1 unless is_valid_date?(month, day)

    gregorian_date(month, day).yday - 1
  end

  def is_valid_date?(month, day)
    valid_month?(month) &&
      day.is_a?(Integer) &&
      day.between?(1, days_in_month(month))
  end

  def get_weekdays_in_month(month)
    return [] unless valid_month?(month)

    first_weekday = gregorian_date(month, 1).wday
    Array.new(days_in_month(month)) do |offset|
      Date::DAYNAMES[(first_weekday + offset) % 7]
    end
  end

  def count_occurrences_of_day(month, target_day)
    return 0 unless valid_month?(month)
    return 0 unless target_day.is_a?(Integer) && target_day.between?(0, 6)

    get_weekdays_in_month(month).count(Date::DAYNAMES[target_day])
  end

  private

  def valid_month?(month)
    month.is_a?(Integer) && month.between?(1, 12)
  end

  def gregorian_date(month, day)
    Date.new(@year, month, day, Date::GREGORIAN)
  end
end