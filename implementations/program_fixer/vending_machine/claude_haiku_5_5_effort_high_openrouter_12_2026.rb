class VendingMachine
  DEFAULT_PRICE = 1.25

  def initialize(items = nil)
    @inventory = []
    @balance = 0.0

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      name = item[:name]
      price = item[:price]
      quantity = item[:quantity]

      next if name.nil? || name.to_s.empty?
      next unless price.is_a?(Numeric) && price.real? && price >= 0
      next unless quantity.is_a?(Integer) && quantity >= 0

      @inventory << { name: name, price: price.to_f, quantity: quantity }
    end
  end

  def insert_money(amount)
    return @balance unless valid_amount?(amount)

    @balance += amount.to_f
  end

  def select_item(name)
    return 'Item not found' if blank_name?(name)

    item = find_item(name)
    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance -= item[:price]
    item[:quantity] -= 1
    "Dispensed #{item[:name]}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(name)
    return 0 if blank_name?(name)

    item = find_item(name)
    item ? item[:quantity] : 0
  end

  def restock(name, quantity)
    return nil if blank_name?(name)
    return nil unless quantity.is_a?(Integer) && quantity > 0

    item = find_item(name)
    if item
      item[:quantity] += quantity
    else
      item = { name: name, price: DEFAULT_PRICE, quantity: quantity }
      @inventory << item
    end
    item[:quantity]
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  attr_reader :balance

  private

  def valid_amount?(amount)
    amount.is_a?(Numeric) &&
      amount.real? &&
      amount.to_f.finite? &&
      amount.to_f > 0
  end

  def blank_name?(name)
    name.nil? || name.to_s.empty?
  end

  def find_item(name)
    @inventory.find { |item| item[:name] == name }
  end
end