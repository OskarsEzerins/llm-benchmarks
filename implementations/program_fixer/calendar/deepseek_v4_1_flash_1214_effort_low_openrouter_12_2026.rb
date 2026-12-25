class Calendar
  MONTH_NAMES = %w[
    January February March April May June
    July August September October November December
  ].freeze

  WEEKDAY_NAMES = %w[
    Sunday Monday Tuesday Wednesday Thursday Friday Saturday
  ].freeze

  DAYS_IN_MONTH = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze

  attr_reader :year

  def initialize(year)
    @year = if year.is_a?(Integer) && year > 0
              year
            elsif year.is_a?(String) && year.match?(/\A\d+\z/)
              year.to_i
            else
              0
            end
  end

  def is_leap_year?
    return false unless @year > 0

    (@year % 4).zero? && ((@year % 100).nonzero? || (@year % 400).zero?)
  end

  def days_in_month(month)
    return 0 unless month.is_a?(Integer) && month.between?(1, 12)
    return 29 if month == 2 && is_leap_year?

    DAYS_IN_MONTH[month - 1]
  end

  def day_of_week(month, day)
    return 0 unless is_valid_date?(month, day)

    y = @year
    m = month
    d = day
    offsets = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]

    y -= 1 if m < 3

    (y + y / 4 - y / 100 + y / 400 + offsets[m - 1] + d) % 7
  end

  def get_month_name(month)
    return "" unless month.is_a?(Integer) && month.between?(1, 12)

    MONTH_NAMES[month - 1]
  end

  def format_date(month, day)
    return "" unless is_valid_date?(month, day)

    format("%04d-%02d-%02d", @year, month, day)
  end

  def get_days_until_date(month, day)
    return 0 unless is_valid_date?(month, day)

    total = 0
    (1...month).each { |m| total += days_in_month(m) }
    total + day - 1
  end

  def is_valid_date?(month, day)
    return false unless @year > 0
    return false unless month.is_a?(Integer) && day.is_a?(Integer)
    return false unless month.between?(1, 12)

    day.between?(1, days_in_month(month))
  end

  def get_weekdays_in_month(month)
    return [] unless month.is_a?(Integer) && month.between?(1, 12)

    days = days_in_month(month)
    return [] if days.zero?

    (1..days).map { |d| WEEKDAY_NAMES[day_of_week(month, d)] }
  end

  def count_occurrences_of_day(month, target_day)
    return 0 unless month.is_a?(Integer) && month.between?(1, 12)
    return 0 unless target_day.is_a?(Integer) && target_day.between?(0, 6)

    days = days_in_month(month)
    (1..days).count { |d| day_of_week(month, d) == target_day }
  end
end