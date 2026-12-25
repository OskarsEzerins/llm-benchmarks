class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @balance = 0.0
    @inventory = []

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name = item[:name]
      price = item[:price]
      quantity = item[:quantity]

      next if invalid_name?(name)
      next unless price.is_a?(Numeric) && price.real?
      next unless quantity.is_a?(Integer) && quantity >= 0

      price = price.to_f
      next unless price.finite? && price >= 0

      @inventory << {
        name: name,
        price: price,
        quantity: quantity
      }
    end
  end

  def insert_money(amount)
    return @balance unless amount.is_a?(Numeric) && amount.real?

    value = amount.to_f
    return @balance unless value.finite? && value > 0

    @balance = (@balance + value).to_f
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    return 'Item not found' if invalid_name?(name)

    item = @inventory.find { |entry| entry[:name] == name }
    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0

    if @balance < item[:price]
      return 'Insufficient funds. Please insert more money.'
    end

    @balance = (@balance - item[:price]).to_f
    item[:quantity] -= 1
    "Dispensed #{name}"
  end

  def check_stock(name)
    return 0 if invalid_name?(name)

    item = @inventory.find { |entry| entry[:name] == name }
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return if invalid_name?(name)
    return unless quantity.is_a?(Integer) && quantity > 0

    item = @inventory.find { |entry| entry[:name] == name }

    if item
      item[:quantity] += quantity
    else
      item = { name: name, price: 1.25, quantity: quantity }
      @inventory << item
    end

    item[:quantity]
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def invalid_name?(name)
    name.nil? || (name.respond_to?(:empty?) && name.empty?)
  end
end