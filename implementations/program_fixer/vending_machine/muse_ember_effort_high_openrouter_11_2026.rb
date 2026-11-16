class VendingMachine
  attr_reader :balance, :inventory

  def initialize(items = nil)
    @balance = 0.0
    @inventory = []

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name = item[:name] || item['name']
      next if name.nil? || (name.respond_to?(:empty?) && name.empty?)

      price = item.key?(:price) ? item[:price] : item['price']
      quantity = item.key?(:quantity) ? item[:quantity] : item['quantity']

      price = price.is_a?(Numeric) ? price.to_f : 0.0
      quantity = quantity.is_a?(Numeric) ? quantity.to_i : 0

      @inventory << { name: name, price: price, quantity: quantity }
    end
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric)
    return unless amount > 0

    @balance += amount.to_f
  end

  def select_item(name)
    return "Item not found" if name.nil? || (name.respond_to?(:empty?) && name.empty?)

    item = @inventory.find { |i| i[:name] == name }
    return "Item not found" if item.nil?

    quantity = (item[:quantity] || 0).to_i
    return "Item out of stock" if quantity <= 0

    price = (item[:price] || 0.0).to_f
    return "Insufficient funds. Please insert more money." if @balance < price

    @balance -= price
    item[:quantity] = quantity - 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(name)
    return 0 if name.nil? || (name.respond_to?(:empty?) && name.empty?)

    item = @inventory.find { |i| i[:name] == name }
    return 0 if item.nil?

    (item[:quantity] || 0).to_i
  end

  def restock(name, qty)
    return if name.nil? || (name.respond_to?(:empty?) && name.empty?)
    return unless qty.is_a?(Numeric)
    return unless qty > 0

    quantity = qty.to_i
    item = @inventory.find { |i| i[:name] == name }

    if item
      item[:quantity] = (item[:quantity] || 0).to_i + quantity
    else
      @inventory << { name: name, price: 1.25, quantity: quantity }
    end
  end

  def get_available_items
    @inventory.select { |i| (i[:quantity] || 0).to_i > 0 }
  end
end