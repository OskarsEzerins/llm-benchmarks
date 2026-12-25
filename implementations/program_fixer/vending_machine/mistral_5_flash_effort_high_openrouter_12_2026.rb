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
      price = item[:price]
      quantity = item[:quantity]

      next unless valid_name?(name)
      next unless valid_price?(price)
      next unless valid_quantity?(quantity, allow_zero: true)

      @inventory << {
        name: name,
        price: price.to_f,
        quantity: quantity.to_i
      }
    end
  end

  def insert_money(amount)
    return unless real_numeric?(amount) && amount > 0

    @balance = (@balance + amount.to_f).to_f
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    return 'Item not found' unless valid_name?(name)

    item = @inventory.find { |entry| entry[:name] == name }
    return 'Item not found' unless item
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (@balance - item[:price]).to_f
    item[:quantity] = item[:quantity].to_i - 1
    "Dispensed #{name}"
  end

  def check_stock(name)
    return 0 unless valid_name?(name)

    item = @inventory.find { |entry| entry[:name] == name }
    item ? item[:quantity].to_i : 0
  end

  def restock(name, quantity)
    return nil unless valid_name?(name)
    return nil unless valid_quantity?(quantity)

    item = @inventory.find { |entry| entry[:name] == name }

    if item
      item[:quantity] = item[:quantity].to_i + quantity.to_i
    else
      item = {
        name: name,
        price: DEFAULT_RESTOCK_PRICE,
        quantity: quantity.to_i
      }
      @inventory << item
    end

    item
  end

  def get_available_items
    @inventory.select { |item| item[:quantity] > 0 }
  end

  private

  def valid_name?(name)
    name.is_a?(String) && !name.empty?
  end

  def real_numeric?(value)
    value.is_a?(Numeric) && value.real?
  rescue ArgumentError, NoMethodError
    false
  end

  def finite_real_numeric?(value)
    real_numeric?(value) &&
      (!value.respond_to?(:finite?) || value.finite?)
  end

  def valid_price?(value)
    finite_real_numeric?(value) && value >= 0
  end

  def valid_quantity?(value, allow_zero: false)
    return false unless finite_real_numeric?(value)
    return false unless value.to_i == value

    allow_zero ? value >= 0 : value > 0
  end
end