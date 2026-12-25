class Calendar
  MONTH_NAMES = %w[
    January February March April May June
    July August September October November December
  ].map(&:freeze).freeze

  WEEKDAY_NAMES = %w[
    Sunday Monday Tuesday Wednesday Thursday Friday Saturday
  ].map(&:freeze).freeze

  MONTH_LENGTHS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31].freeze
  WEEKDAY_OFFSETS = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4].freeze

  attr_reader :year

  def initialize(year)
    @valid_year = year.is_a?(Integer) && year.positive?
    @year = @valid_year ? year : 0
  end

  def is_leap_year?
    @valid_year && (year % 4).zero? &&
      (!(year % 100).zero? || (year % 400).zero?)
  end

  def days_in_month(month)
    return 0 unless @valid_year && valid_month?(month)
    return 29 if month == 2 && is_leap_year?

    MONTH_LENGTHS[month - 1]
  end

  def day_of_week(month, day)
    return -1 unless is_valid_date?(month, day)

    adjusted_year = month < 3 ? year - 1 : year
    (adjusted_year + adjusted_year / 4 - adjusted_year / 100 +
      adjusted_year / 400 + WEEKDAY_OFFSETS[month - 1] + day) % 7
  end

  def get_month_name(month)
    return "" unless valid_month?(month)

    MONTH_NAMES[month - 1].dup
  end

  def format_date(month, day)
    return "" unless is_valid_date?(month, day)

    format("%04d-%02d-%02d", year, month, day)
  end

  def get_days_until_date(month, day)
    return -1 unless is_valid_date?(month, day)

    (1...month).sum { |m| days_in_month(m) } + day - 1
  end

  def is_valid_date?(month, day)
    @valid_year && valid_month?(month) &&
      day.is_a?(Integer) && day >= 1 && day <= days_in_month(month)
  end

  def get_weekdays_in_month(month)
    length = days_in_month(month)
    return [] if length.zero?

    (1..length).map { |day| WEEKDAY_NAMES[day_of_week(month, day)].dup }
  end

  def count_occurrences_of_day(month, target_day)
    return 0 unless target_day.is_a?(Integer) && (0..6).cover?(target_day)

    length = days_in_month(month)
    return 0 if length.zero?

    (1..length).count { |day| day_of_week(month, day) == target_day }
  end

  private

  def valid_month?(month)
    month.is_a?(Integer) && (1..12).cover?(month)
  end
end