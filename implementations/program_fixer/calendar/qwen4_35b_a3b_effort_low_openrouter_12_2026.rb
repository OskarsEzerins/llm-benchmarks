class Calendar
  MONTH_DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze
  MONTH_NAMES = %w[January February March April May June July August September October November December].freeze
  DAY_NAMES = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze

  def initialize(year)
    @year = normalize_year(year)
  end

  attr_reader :year

  def is_leap_year?
    return false unless @year.is_a?(Integer)
    (@year % 4).zero? && !((@year % 100).zero? && !(@year % 400).zero?)
  end

  def days_in_month(month)
    return 0 unless valid_month?(month)
    return 29 if month == 2 && is_leap_year?
    MONTH_DAYS[month - 1]
  end

  def day_of_week(month, day)
    return nil unless is_valid_date?(month, day)
    y = @year
    y -= 1 if month < 3
    t = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]
    (y + y / 4 - y / 100 + y / 400 + t[month - 1] + day) % 7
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
    return false unless valid_month?(month)
    return false unless day.is_a?(Integer)
    day >= 1 && day <= days_in_month(month)
  end

  def get_weekdays_in_month(month)
    return [] unless valid_month?(month)
    weekdays = []
    (1..days_in_month(month)).each do |d|
      dow = day_of_week(month, d)
      weekdays << DAY_NAMES[dow] if dow
    end
    weekdays
  end

  def count_occurrences_of_day(month, target_day)
    return 0 unless valid_month?(month)
    return 0 unless target_day.is_a?(Integer) && target_day.between?(0, 6)
    count = 0
    (1..days_in_month(month)).each do |d|
      count += 1 if day_of_week(month, d) == target_day
    end
    count
  end

  private

  def normalize_year(value)
    candidate =
      if value.is_a?(Integer)
        value
      elsif value.is_a?(String)
        Integer(value.strip, 10) rescue nil
      elsif value.is_a?(Float)
        value.finite? ? value.to_i : nil
      end
    return nil unless candidate.is_a?(Integer)
    candidate.negative? ? nil : candidate
  end

  def valid_month?(month)
    month.is_a?(Integer) && month.between?(1, 12)
  end
end