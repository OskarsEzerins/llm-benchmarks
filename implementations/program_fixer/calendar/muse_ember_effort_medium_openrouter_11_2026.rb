class Calendar
  attr_reader :year

  def initialize(year)
    y = year.is_a?(Integer) ? year : year.to_s.to_i
    @year = y > 0 ? y : 0
  end

  def is_leap_year?
    y = @year.to_i
    (y % 4).zero? && (((y % 100).nonzero?) || (y % 400).zero?)
  end

  def days_in_month(month)
    return 0 if month.nil?
    m = month.to_i
    return 0 if m < 1 || m > 12
    return 29 if m == 2 && is_leap_year?
    days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    days[m - 1]
  end

  def day_of_week(month, day)
    return 0 if month.nil? || day.nil?
    m = month.to_i
    d = day.to_i
    return 0 if m < 1 || m > 12 || d < 1 || d > 31
    y = @year.to_i
    mm = m
    yy = y
    if mm < 3
      mm += 12
      yy -= 1
    end
    k = yy % 100
    j = yy / 100
    h = (d + (13 * (mm + 1)) / 5 + k + k / 4 + j / 4 + 5 * j) % 7
    (h + 6) % 7
  end

  def get_month_name(month)
    return "" if month.nil?
    m = month.to_i
    return "" if m < 1 || m > 12
    %w[January February March April May June July August September October November December][m - 1]
  end

  def format_date(month, day)
    m = month.nil? ? 0 : month.to_i
    d = day.nil? ? 0 : day.to_i
    format("%04d-%02d-%02d", @year.to_i, m, d)
  end

  def get_days_until_date(month, day)
    return 0 if month.nil? || day.nil?
    m = month.to_i
    d = day.to_i
    return 0 if m < 1 || m > 12 || d < 1 || d > days_in_month(m)
    total = 0
    (1...m).each { |mm| total += days_in_month(mm) }
    total + d - 1
  end

  def is_valid_date?(month, day)
    return false if month.nil? || day.nil?
    m = month.to_i
    d = day.to_i
    return false if m < 1 || m > 12
    return false if d < 1 || d > days_in_month(m)
    true
  end

  def get_weekdays_in_month(month)
    weekdays = []
    return weekdays if month.nil?
    (1..days_in_month(month)).each do |d|
      name = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday][day_of_week(month, d)]
      weekdays << name
    end
    weekdays
  end

  def count_occurrences_of_day(month, target_day)
    count = 0
    return 0 if month.nil? || target_day.nil?
    (1..days_in_month(month)).each do |d|
      count += 1 if day_of_week(month, d) == target_day.to_i
    end
    count
  end
end