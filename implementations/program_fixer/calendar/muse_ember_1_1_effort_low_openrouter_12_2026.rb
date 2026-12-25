class Calendar
  attr_reader :year

  def initialize(year)
    @year = year.is_a?(Integer) && year > 0 ? year : 0
  end

  def is_leap_year?
    y = @year
    return false unless y.is_a?(Integer)
    (y % 4).zero? && ((y % 100).nonzero? || (y % 400).zero?)
  end

  def days_in_month(month)
    return 0 unless month.is_a?(Integer) && month >= 1 && month <= 12
    days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    return 29 if month == 2 && is_leap_year?
    days[month - 1]
  end

  def is_valid_date?(month, day)
    return false unless month.is_a?(Integer) && day.is_a?(Integer)
    return false if month < 1 || month > 12
    return false if day < 1 || day > days_in_month(month)
    true
  rescue StandardError
    false
  end

  def day_of_week(month, day)
    return -1 unless is_valid_date?(month, day)
    t = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]
    y = month < 3 ? @year - 1 : @year
    (y + y / 4 - y / 100 + y / 400 + t[month - 1] + day) % 7
  rescue StandardError
    -1
  end

  def get_month_name(month)
    return nil unless month.is_a?(Integer) && month >= 1 && month <= 12
    %w[January February March April May June July August September October November December][month - 1]
  end

  def format_date(month, day)
    m = month.is_a?(Integer) ? month : month.to_i
    d = day.is_a?(Integer) ? day : day.to_i
    format("%04d-%02d-%02d", @year, m, d)
  rescue StandardError
    format("%04d-%02d-%02d", @year, 0, 0)
  end

  def get_days_until_date(month, day)
    return 0 unless is_valid_date?(month, day)
    total = 0
    (1...month).each { |m| total += days_in_month(m) }
    total + day - 1
  rescue StandardError
    0
  end

  def get_weekdays_in_month(month)
    weekdays = []
    return weekdays unless month.is_a?(Integer) && month >= 1 && month <= 12
    (1..days_in_month(month)).each do |d|
      name = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday][day_of_week(month, d)]
      weekdays << name if name
    end
    weekdays
  end

  def count_occurrences_of_day(month, target_day)
    count = 0
    return count unless month.is_a?(Integer) && month >= 1 && month <= 12
    return count unless target_day.is_a?(Integer) && target_day >= 0 && target_day <= 6
    (1..days_in_month(month)).each do |d|
      count += 1 if day_of_week(month, d) == target_day
    end
    count
  end
end