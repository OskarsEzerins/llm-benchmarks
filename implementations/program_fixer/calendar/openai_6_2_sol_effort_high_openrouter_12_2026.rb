require "date"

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

    Date.new(@year, month, -1, Date::GREGORIAN).day
  end

  def day_of_week(month, day)
    return -1 unless is_valid_date?(month, day)

    Date.new(@year, month, day, Date::GREGORIAN).wday
  end

  def get_month_name(month)
    return "" unless valid_month?(month)

    Date::MONTHNAMES[month]
  end

  def format_date(month, day)
    return "" unless is_valid_date?(month, day)

    format("%04d-%02d-%02d", @year, month, day)
  end

  def get_days_until_date(month, day)
    return -1 unless is_valid_date?(month, day)

    Date.new(@year, month, day, Date::GREGORIAN).yday - 1
  end

  def is_valid_date?(month, day)
    day.is_a?(Integer) && day.positive? && day <= days_in_month(month)
  end

  def get_weekdays_in_month(month)
    return [] unless valid_month?(month)

    first_weekday = day_of_week(month, 1)
    Array.new(days_in_month(month)) do |offset|
      Date::DAYNAMES[(first_weekday + offset) % 7]
    end
  end

  def count_occurrences_of_day(month, day_of_week)
    return 0 unless day_of_week.is_a?(Integer) && day_of_week.between?(0, 6)

    get_weekdays_in_month(month).count(Date::DAYNAMES[day_of_week])
  end

  private

  def valid_month?(month)
    month.is_a?(Integer) && month.between?(1, 12)
  end
end