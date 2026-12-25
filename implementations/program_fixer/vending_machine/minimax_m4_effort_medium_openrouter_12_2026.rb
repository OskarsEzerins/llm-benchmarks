class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @inventory = normalize_items(items)
    @balance = 0.0
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric)

    begin
      value = Float(amount)
    rescue StandardError
      return
    end

    return unless value.finite? && value.positive?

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
      item = { name: name, price: 1.25, quantity: quantity }
      @inventory << item
    end

    item
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def normalize_items(items)
    return [] unless items.is_a?(Array)

    items.each_with_object([]) do |item, inventory|
      next unless item.is_a?(Hash)
      next unless valid_name?(item[:name])

      price = normalize_price(item[:price])
      quantity = item[:quantity]

      next if price.nil?
      next unless quantity.is_a?(Integer) && quantity >= 0

      inventory << {
        name: item[:name],
        price: price,
        quantity: quantity
      }
    end
  end

  def normalize_price(price)
    return unless price.is_a?(Numeric)

    value = Float(price)
    return unless value.finite? && value >= 0.0

    value
  rescue StandardError
    nil
  end

  def find_item(name)
    return unless valid_name?(name)

    @inventory.find { |item| item[:name] == name }
  end

  def valid_name?(name)
    name.is_a?(String) && !name.empty?
  end
end