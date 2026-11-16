require 'date'

class Calendar
  attr_reader :year

  def initialize(year)
    y = year.is_a?(Integer) ? year : year.to_s.to_i
    @year = y > 0 ? y : 0
  end

  def is_leap_year?
    return false if @year.nil? || @year <= 0
    (@year % 4).zero? && (!(@year % 100).zero? || (@year % 400).zero?)
  end

  def days_in_month(month)
    return 0 if month.nil?
    m = month.to_i
    return 0 if m < 1 || m > 12
    days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    return 29 if m == 2 && is_leap_year?
    days[m - 1]
  end

  def day_of_week(month, day)
    return 0 unless is_valid_date?(month, day)
    Date.new(@year, month.to_i, day.to_i).wday
  rescue StandardError
    0
  end

  def get_month_name(month)
    return "" if month.nil?
    m = month.to_i
    return "" if m < 1 || m > 12
    %w[January February March April May June July August September October November December][m - 1]
  end

  def format_date(month, day)
    format("%04d-%02d-%02d", @year.to_i, month.to_i, day.to_i)
  end

  def get_days_until_date(month, day)
    return 0 unless is_valid_date?(month, day)
    total = 0
    (1...month.to_i).each { |m| total += days_in_month(m) }
    total + day.to_i - 1
  end

  def is_valid_date?(month, day)
    return false if month.nil? || day.nil?
    m = month.to_i
    d = day.to_i
    return false if m < 1 || m > 12
    return false if d < 1 || d > days_in_month(m)
    true
  rescue StandardError
    false
  end

  def get_weekdays_in_month(month)
    return [] if month.nil? || month.to_i < 1 || month.to_i > 12
    weekdays = []
    (1..days_in_month(month)).each do |d|
      name = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday][day_of_week(month, d)]
      weekdays << name
    end
    weekdays
  end

  def count_occurrences_of_day(month, target_day)
    return 0 if month.nil? || target_day.nil?
    m = month.to_i
    return 0 if m < 1 || m > 12
    count = 0
    (1..days_in_month(m)).each do |d|
      count += 1 if day_of_week(m, d) == target_day.to_i
    end
    count
  end
end