class VendingMachine
  DEFAULT_RESTOCK_PRICE = 1.25

  attr_reader :balance

  def initialize(items = nil)
    @inventory = []
    @balance = 0.0

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name = item[:name]
      price = normalize_price(item[:price])
      quantity = item[:quantity]

      next unless valid_name?(name)
      next if price.nil?
      next unless quantity.is_a?(Integer) && quantity >= 0

      @inventory << {
        name: name,
        price: price,
        quantity: quantity
      }
    end
  end

  def insert_money(amount)
    value = normalize_positive_amount(amount)
    return if value.nil?

    @balance = (@balance + value).to_f
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    item = find_item(name)

    return "Item not found" if item.nil?
    return "Item out of stock" if item[:quantity] <= 0
    return "Insufficient funds. Please insert more money." if @balance < item[:price]

    @balance = (@balance - item[:price]).to_f
    item[:quantity] -= 1

    "Dispensed #{name}"
  end

  def check_stock(name)
    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return unless valid_name?(name)
    return unless quantity.is_a?(Integer) && quantity.positive?

    item = find_item(name)

    if item
      item[:quantity] += quantity
    else
      item = {
        name: name,
        price: DEFAULT_RESTOCK_PRICE,
        quantity: quantity
      }
      @inventory << item
    end

    item
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def find_item(name)
    return nil unless valid_name?(name)

    @inventory.find { |item| item[:name] == name }
  end

  def valid_name?(name)
    name.is_a?(String) && !name.empty?
  end

  def normalize_price(price)
    return nil unless price.is_a?(Numeric)

    value = price.to_f
    return nil unless value.finite? && value >= 0.0

    value
  rescue StandardError
    nil
  end

  def normalize_positive_amount(amount)
    return nil unless amount.is_a?(Numeric)
    return nil unless amount.respond_to?(:positive?) && amount.positive?

    value = amount.to_f
    return nil unless value.finite? && value.positive?

    value
  rescue StandardError
    nil
  end
end