class VendingMachine
  DEFAULT_RESTOCK_PRICE = 1.25

  attr_reader :balance

  def initialize(items = nil)
    @inventory = normalize_items(items)
    @balance   = 0.0
  end

  def inventory
    @inventory
  end

  # Accepts only positive numeric amounts; keeps balance as a Float.
  def insert_money(amount)
    return @balance unless valid_amount?(amount)

    @balance += amount.to_f
    @balance
  end

  # Returns the current balance and resets it to 0.0
  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    return 'Item not found' unless valid_label?(name)

    item = find_item(name)
    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0

    price = item[:price].to_f
    return 'Insufficient funds. Please insert more money.' if @balance < price

    @balance = round_money(@balance - price)
    item[:quantity] -= 1

    "Dispensed #{name}"
  end

  def check_stock(name)
    item = valid_label?(name) ? find_item(name) : nil
    item ? item[:quantity] : 0
  end

  # Adds to an existing item, or creates a new one priced at 1.25
  def restock(name, quantity)
    return false unless valid_label?(name)

    qty = to_positive_integer(quantity)
    return false if qty.nil?

    item = find_item(name)
    if item
      item[:quantity] += qty
    else
      item = { name: name.to_s, price: DEFAULT_RESTOCK_PRICE, quantity: qty }
      @inventory << item
    end

    item
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def find_item(name)
    return nil unless valid_label?(name)

    target = name.to_s
    @inventory.find { |item| item[:name].to_s == target }
  end

  def normalize_items(items)
    source = items.is_a?(Array) ? items : []

    source.each_with_object([]) do |raw, result|
      next unless raw.is_a?(Hash)

      symbolized = {}
      raw.each do |key, value|
        symbolized[key.is_a?(String) ? key.to_sym : key] = value
      end

      label = symbolized[:name]
      next if label.nil? || label.to_s.empty?

      result << {
        name:     label.to_s,
        price:    to_float(symbolized[:price], 0.0),
        quantity: to_non_negative_integer(symbolized[:quantity])
      }
    end
  end

  def valid_label?(label)
    return false if label.nil?

    !label.to_s.strip.empty?
  end

  def valid_amount?(amount)
    return false unless amount.is_a?(Numeric) && !amount.is_a?(Complex)

    value = amount.to_f
    value > 0.0 && value.finite?
  rescue StandardError
    false
  end

  def to_float(value, default = 0.0)
    value.is_a?(Numeric) ? value.to_f : default
  end

  def to_non_negative_integer(value)
    number = value.is_a?(Numeric) ? value.to_i : 0
    number.negative? ? 0 : number
  end

  def to_positive_integer(value)
    return nil unless value.is_a?(Numeric) && !value.is_a?(Complex)

    number = value.to_i
    return nil if number <= 0

    number
  end

  def round_money(value)
    value.round(2)
  end
end