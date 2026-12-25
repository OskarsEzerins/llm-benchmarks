class VendingMachine
  DEFAULT_PRICE = 1.25

  attr_reader :balance, :inventory

  def initialize(items = nil)
    @inventory = []
    @balance   = 0.0

    if items.is_a?(Array)
      items.each do |item|
        next unless item.is_a?(Hash)

        name     = item[:name]
        price    = item[:price]
        quantity = item[:quantity]

        next if name.nil? || name.to_s.empty?
        next unless valid_number?(price) && price >= 0

        quantity = quantity.is_a?(Numeric) && quantity.respond_to?(:to_i) && quantity.to_i > 0 ? quantity.to_i : 0

        @inventory << { name: name, price: price.to_f, quantity: quantity }
      end
    end
  end

  def insert_money(amount)
    return unless valid_number?(amount) && amount > 0

    @balance = (@balance + amount.to_f).round(2)
  end

  def select_item(label)
    return 'Item not found' if label.nil? || (label.respond_to?(:empty?) && label.empty?)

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
    return if label.nil? || (label.respond_to?(:empty?) && label.empty?)
    return unless qty.is_a?(Integer) && qty > 0

    item = find_item(label)
    if item
      item[:quantity] += qty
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
    return false unless value.is_a?(Integer) || value.is_a?(Float) || value.is_a?(Rational)
    return false if value.respond_to?(:nan?) && value.nan?
    return false if value.respond_to?(:infinite?) && value.infinite?

    true
  end
end