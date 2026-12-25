class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @inventory = if items.is_a?(Array)
                   items.select { |i| i.is_a?(Hash) && i.key?(:name) && i.key?(:price) && i.key?(:quantity) }
                        .map { |i| { name: i[:name], price: i[:price].to_f, quantity: i[:quantity].to_i } }
                 else
                   []
                 end
    @balance = 0.0
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric) && amount > 0

    @balance += amount.to_f
  end

  def select_item(label)
    return 'Item not found' if label.nil? || (label.is_a?(String) && label.empty?)

    item = @inventory.find { |i| i[:name] == label }

    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance -= item[:price].to_f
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

    item = @inventory.find { |i| i[:name] == label }
    item ? item[:quantity].to_i : 0
  end

  def restock(label, qty)
    return if label.nil? || (label.is_a?(String) && label.empty?)
    return unless qty.is_a?(Numeric) && qty > 0

    quantity = qty.to_i
    stock = @inventory.find { |i| i[:name] == label }
    if stock
      stock[:quantity] += quantity
    else
      @inventory << { name: label, price: 1.25, quantity: quantity }
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity] > 0 }
  end
end