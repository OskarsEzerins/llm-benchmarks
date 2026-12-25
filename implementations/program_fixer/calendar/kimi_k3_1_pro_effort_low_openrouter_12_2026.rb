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
    return nil unless month.is_a?(Integer) && month.between?(1, 12)

    Date.new(@year, month, -1).day
  end

  def day_of_week(month, day)
    return nil unless is_valid_date?(month, day)

    Date.new(@year, month, day).wday
  end

  def get_month_name(month)
    return nil unless month.is_a?(Integer) && month.between?(1, 12)

    Date::MONTHNAMES[month]
  end

  def format_date(month, day)
    return nil unless is_valid_date?(month, day)

    format('%04d-%02d-%02d', @year, month, day)
  end

  def get_days_until_date(month, day)
    return nil unless is_valid_date?(month, day)

    Date.new(@year, month, day).yday - 1
  end

  def is_valid_date?(month, day)
    return false unless month.is_a?(Integer) && day.is_a?(Integer)
    return false unless month.between?(1, 12)

    day.between?(1, days_in_month(month))
  end

  def get_weekdays_in_month(month)
    days = days_in_month(month)
    return [] unless days

    (1..days).map do |day|
      Date::DAYNAMES[day_of_week(month, day)]
    end
  end

  def count_occurrences_of_day(month, target_day)
    days = days_in_month(month)
    return 0 unless days && target_day.is_a?(Integer) && target_day.between?(0, 6)

    (1..days).count { |day| day_of_week(month, day) == target_day }
  end
end