require 'date'

class Calendar
  attr_reader :year

  def initialize(year)
    y = nil
    if year.is_a?(Integer)
      y = year
    elsif year.is_a?(String) && year.strip.match?(/\A-?\d+\z/)
      y = year.strip.to_i
    elsif year.is_a?(Numeric)
      y = year.to_i
    end
    @year = (y && y > 0) ? y : 2000
  end

  def is_leap_year?
    return false unless @year.is_a?(Integer)
    (@year % 4).zero? && ((@year % 100).nonzero? || (@year % 400).zero?)
  end

  def days_in_month(month)
    return 0 unless month.is_a?(Integer) && (1..12).include?(month)
    days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    return 29 if month == 2 && is_leap_year?
    days[month - 1]
  end

  def day_of_week(month, day)
    return 0 unless is_valid_date?(month, day)
    Date.new(@year, month, day).wday
  rescue StandardError
    0
  end

  def get_month_name(month)
    return "" unless month.is_a?(Integer) && (1..12).include?(month)
    %w[January February March April May June July August September October November December][month - 1]
  end

  def format_date(month, day)
    m = month.is_a?(Integer) ? month : 0
    d = day.is_a?(Integer) ? day : 0
    format("%04d-%02d-%02d", @year, m, d)
  end

  def get_days_until_date(month, day)
    return 0 unless is_valid_date?(month, day)
    total = 0
    (1...month).each { |m| total += days_in_month(m) }
    total + day - 1
  end

  def is_valid_date?(month, day)
    return false unless month.is_a?(Integer) && day.is_a?(Integer)
    return false if month < 1 || month > 12
    return false if day < 1 || day > days_in_month(month)
    true
  end

  def get_weekdays_in_month(month)
    return [] unless month.is_a?(Integer) && (1..12).include?(month)
    weekdays = []
    (1..days_in_month(month)).each do |d|
      name = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday][day_of_week(month, d)]
      weekdays << name
    end
    weekdays
  end

  def count_occurrences_of_day(month, target_day)
    return 0 unless month.is_a?(Integer) && (1..12).include?(month)
    return 0 unless target_day.is_a?(Integer) && (0..6).include?(target_day)
    count = 0
    (1..days_in_month(month)).each do |d|
      count += 1 if day_of_week(month, d) == target_day
    end
    count
  end
end