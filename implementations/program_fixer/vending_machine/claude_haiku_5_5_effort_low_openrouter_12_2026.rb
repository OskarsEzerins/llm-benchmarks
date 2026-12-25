class VendingMachine
  def initialize(items = nil)
    @inventory = []
    if items.is_a?(Array)
      items.each do |item|
        next unless item.is_a?(Hash)
        name = item[:name]
        price = item[:price]
        quantity = item[:quantity]
        next if name.nil? || name.to_s.empty?
        next unless price.is_a?(Numeric) && quantity.is_a?(Numeric)
        @inventory << {
          name: name,
          price: price.to_f,
          quantity: quantity.to_i
        }
      end
    end
    @balance = 0.0
  end

  attr_reader :balance

  def insert_money(amount)
    return unless amount.is_a?(Numeric)
    return unless amount > 0
    @balance = (@balance + amount.to_f).to_f
  end

  def select_item(name)
    return 'Item not found' if name.nil? || name.to_s.empty?

    item = @inventory.find { |i| i[:name] == name }

    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (@balance - item[:price]).to_f
    item[:quantity] -= 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(name)
    return 0 if name.nil?
    item = @inventory.find { |i| i[:name] == name }
    item ? item[:quantity].to_i : 0
  end

  def restock(name, quantity)
    return unless name && !name.to_s.empty?
    return unless quantity.is_a?(Integer) && quantity > 0

    stock = @inventory.find { |i| i[:name] == name }
    if stock
      stock[:quantity] += quantity
    else
      @inventory << { name: name, price: 1.25, quantity: quantity }
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity] > 0 }
  end
end