class Calendar
  MONTH_DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze
  MONTH_NAMES = %w[January February March April May June July August September October November December].freeze
  WEEKDAY_NAMES = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze

  attr_reader :year

  def initialize(year)
    @year = year.is_a?(Integer) && year >= 0 ? year : nil
  end

  def is_leap_year?
    return false unless valid_year?
    (@year % 4 == 0 && @year % 100 != 0) || (@year % 400 == 0)
  end

  def days_in_month(month)
    return nil unless valid_year? && valid_month?(month)
    days = MONTH_DAYS[month - 1]
    days += 1 if month == 2 && is_leap_year?
    days
  end

  def day_of_week(month, day)
    return nil unless is_valid_date?(month, day)

    y = @year
    m = month
    d = day
    y -= 1 if m < 3
    t = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]
    (y + y / 4 - y / 100 + y / 400 + t[m - 1] + d) % 7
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
    total = 0
    (1...month).each { |m| total += days_in_month(m) }
    total + day - 1
  end

  def is_valid_date?(month, day)
    return false unless valid_year?
    return false unless month.is_a?(Integer) && day.is_a?(Integer)
    return false unless valid_month?(month)
    return false unless day >= 1 && day <= days_in_month(month)
    true
  end

  def get_weekdays_in_month(month)
    return [] unless valid_year? && valid_month?(month)
    (1..days_in_month(month)).map { |d| WEEKDAY_NAMES[day_of_week(month, d)] }
  end

  def count_occurrences_of_day(month, target_day)
    return 0 unless valid_year? && valid_month?(month)
    (1..days_in_month(month)).count { |d| day_of_week(month, d) == target_day }
  end

  private

  def valid_year?
    !@year.nil?
  end

  def valid_month?(month)
    month.is_a?(Integer) && month >= 1 && month <= 12
  end
end