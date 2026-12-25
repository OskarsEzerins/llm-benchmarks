class Calendar
  MONTH_NAMES = %w[January February March April May June July August September October November December].freeze
  DAY_NAMES = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday].freeze
  DAYS_IN_MONTH = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze
  SAKAMOTO_OFFSETS = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4].freeze
  DEFAULT_YEAR = 2024

  attr_reader :year

  def initialize(year)
    @year = parse_year(year)
  end

  def is_leap_year?
    (year % 4).zero? && ((year % 100).nonzero? || (year % 400).zero?)
  end

  def days_in_month(month)
    return nil unless valid_month?(month)
    return 29 if month == 2 && is_leap_year?

    DAYS_IN_MONTH[month - 1]
  end

  def day_of_week(month, day)
    return nil unless valid_date?(month, day)

    y = month < 3 ? year - 1 : year
    (y + y / 4 - y / 100 + y / 400 + SAKAMOTO_OFFSETS[month - 1] + day) % 7
  end

  def get_month_name(month)
    return nil unless valid_month?(month)

    MONTH_NAMES[month - 1]
  end

  def format_date(month, day)
    return nil unless valid_date?(month, day)

    format("%04d-%02d-%02d", year, month, day)
  end

  def get_days_until_date(month, day)
    return nil unless valid_date?(month, day)

    total = 0
    (1...month).each { |m| total += days_in_month(m) }
    total + day - 1
  end

  def is_valid_date?(month, day)
    valid_date?(month, day)
  end

  def get_weekdays_in_month(month)
    return [] unless valid_month?(month)

    (1..days_in_month(month)).map { |d| DAY_NAMES[day_of_week(month, d)] }
  end

  def count_occurrences_of_day(month, target_day)
    return 0 unless valid_month?(month)
    return 0 unless target_day.is_a?(Integer) && target_day.between?(0, 6)

    (1..days_in_month(month)).count { |d| day_of_week(month, d) == target_day }
  end

  private

  def parse_year(value)
    case value
    when Integer
      value.positive? ? value : DEFAULT_YEAR
    when String
      stripped = value.strip
      if stripped.match?(/\A\d+\z/) && stripped.to_i.positive?
        stripped.to_i
      else
        DEFAULT_YEAR
      end
    else
      DEFAULT_YEAR
    end
  end

  def valid_month?(month)
    month.is_a?(Integer) && month.between?(1, 12)
  end

  def valid_date?(month, day)
    return false unless valid_month?(month) && day.is_a?(Integer)

    day.between?(1, days_in_month(month))
  end
end