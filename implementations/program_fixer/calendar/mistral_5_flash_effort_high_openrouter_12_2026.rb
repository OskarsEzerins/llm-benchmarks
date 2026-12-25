class Calendar
  MONTH_NAMES = %w[
    January February March April May June
    July August September October November December
  ].freeze

  DAY_NAMES = %w[
    Sunday Monday Tuesday Wednesday Thursday Friday Saturday
  ].freeze

  MONTH_DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze

  attr_reader :year

  def initialize(year)
    @year = year.is_a?(Integer) && year.positive? ? year : 0
  end

  def is_leap_year?
    return false unless valid_year?

    (@year % 400).zero? || ((@year % 4).zero? && !(@year % 100).zero?)
  end

  def days_in_month(month)
    return nil unless valid_month?(month)
    return is_leap_year? ? 29 : 28 if month == 2

    MONTH_DAYS[month - 1]
  end

  def day_of_week(month, day)
    return nil unless is_valid_date?(month, day)

    previous_year = @year - 1
    days_before_year = (365 * previous_year) +
                       (previous_year / 4) -
                       (previous_year / 100) +
                       (previous_year / 400)

    days_before_month = (1...month).inject(0) do |total, current_month|
      total + days_in_month(current_month)
    end

    (days_before_year + days_before_month + day) % 7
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

    days_before_month = (1...month).inject(0) do |total, current_month|
      total + days_in_month(current_month)
    end

    days_before_month + day - 1
  end

  def is_valid_date?(month, day)
    return false unless valid_year? && valid_month?(month)
    return false unless day.is_a?(Integer)

    day >= 1 && day <= days_in_month(month)
  end

  def get_weekdays_in_month(month)
    return [] unless valid_year? && valid_month?(month)

    (1..days_in_month(month)).map do |day|
      DAY_NAMES[day_of_week(month, day)]
    end
  end

  def count_occurrences_of_day(month, target_day)
    return 0 unless valid_year? && valid_month?(month)
    return 0 unless target_day.is_a?(Integer) && (0..6).cover?(target_day)

    (1..days_in_month(month)).count do |day|
      day_of_week(month, day) == target_day
    end
  end

  private

  def valid_year?
    @year.is_a?(Integer) && @year.positive?
  end

  def valid_month?(month)
    month.is_a?(Integer) && (1..12).cover?(month)
  end
end