class VendingMachine
  attr_reader :balance, :inventory

  def initialize(items = nil)
    @inventory = []
    @balance   = 0.0

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name = item[:name] || item['name']
      next if name.nil? || name.to_s.strip.empty?

      price    = item[:price] || item['price'] || 1.25
      quantity = item[:quantity] || item['quantity'] || 0

      price    = 1.25 unless price.is_a?(Numeric) && price >= 0
      quantity = 0 unless quantity.is_a?(Numeric) && quantity >= 0

      @inventory << {
        name: name.to_s,
        price: price.to_f,
        quantity: quantity.to_i
      }
    end
  end

  def insert_money(amount)
    return false unless amount.is_a?(Numeric)
    return false if amount.is_a?(Float) && (amount.nan? || amount.infinite?)
    return false unless amount > 0

    @balance = (@balance + amount.to_f).round(2)
    true
  end

  def return_change
    change   = @balance.to_f
    @balance = 0.0
    change
  end

  def select_item(label)
    return 'Item not found' if label.nil? || label.to_s.strip.empty?

    item = @inventory.find { |i| i[:name] == label }

    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity].to_i <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (@balance - item[:price].to_f).round(2)
    item[:quantity] = item[:quantity].to_i - 1
    "Dispensed #{label}"
  end

  def check_stock(label)
    return 0 if label.nil? || label.to_s.strip.empty?

    item = @inventory.find { |i| i[:name] == label }
    item ? item[:quantity].to_i : 0
  end

  def restock(label, qty)
    return false if label.nil? || label.to_s.strip.empty?
    return false unless qty.is_a?(Numeric)
    return false if qty.is_a?(Float) && (qty.nan? || qty.infinite?)
    return false unless qty > 0

    quantity = qty.to_i
    return false if quantity <= 0

    item = @inventory.find { |i| i[:name] == label }

    if item
      item[:quantity] = item[:quantity].to_i + quantity
    else
      @inventory << { name: label.to_s, price: 1.25, quantity: quantity }
    end

    true
  end

  def get_available_items
    @inventory.select { |i| i[:quantity].to_i > 0 }
  end
end