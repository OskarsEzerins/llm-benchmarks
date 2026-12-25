class VendingMachine
  attr_reader :balance, :inventory

  DEFAULT_PRICE = 1.25

  def initialize(items = nil)
    @inventory = []
    @balance   = 0.0

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name     = item[:name]
      price    = item[:price]
      quantity = item[:quantity]

      next if name.nil? || name.to_s.empty?
      next unless valid_number?(price) && price >= 0

      quantity = 0 unless valid_number?(quantity) && quantity >= 0

      @inventory << { name: name, price: price.to_f, quantity: quantity.to_i }
    end
  end

  def insert_money(amount)
    return unless valid_number?(amount) && amount > 0

    @balance = (@balance + amount.to_f).round(2)
  end

  def select_item(label)
    return 'Item not found' if label.nil? || label.to_s.empty?

    item = find_item(label)

    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (@balance - item[:price]).round(2)
    item[:quantity] -= 1
    "Dispensed #{label}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(label)
    return 0 if label.nil?

    item = find_item(label)
    item ? item[:quantity] : 0
  end

  def restock(label, qty)
    return if label.nil? || label.to_s.empty?
    return unless valid_number?(qty) && qty > 0

    qty = qty.to_i
    return unless qty > 0

    stock = find_item(label)
    if stock
      stock[:quantity] += qty
    else
      @inventory << { name: label, price: DEFAULT_PRICE, quantity: qty }
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity] > 0 }
  end

  private

  def find_item(label)
    @inventory.find { |i| i[:name] == label }
  end

  def valid_number?(value)
    return false unless value.is_a?(Numeric)
    return false if value.respond_to?(:nan?) && value.nan?
    return false if value.respond_to?(:infinite?) && value.infinite?

    true
  end
end