class VendingMachine
  attr_reader :balance, :inventory

  def initialize(items = nil)
    @inventory = if items.is_a?(Array)
                   items.select do |i|
                     i.is_a?(Hash) &&
                       i[:name].is_a?(String) && !i[:name].empty? &&
                       i[:price].is_a?(Numeric) && i[:price] >= 0 &&
                       i[:quantity].is_a?(Numeric) && i[:quantity] >= 0
                   end.map do |i|
                     {
                       name: i[:name],
                       price: i[:price].to_f,
                       quantity: i[:quantity].to_i
                     }
                   end
                 else
                   []
                 end
    @balance = 0.0
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric) && amount > 0

    @balance = (@balance + amount.to_f).round(2)
  end

  def select_item(label)
    return 'Item not found' if label.nil? || !label.is_a?(String) || label.empty?

    item = @inventory.find { |i| i[:name] == label }

    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity] <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance = (@balance - item[:price].to_f).round(2)
    item[:quantity] -= 1
    "Dispensed #{label}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(label)
    return 0 if label.nil? || !label.is_a?(String) || label.empty?

    thing = @inventory.find { |i| i[:name] == label }
    thing ? thing[:quantity].to_i : 0
  end

  def restock(label, qty)
    return if label.nil? || !label.is_a?(String) || label.empty?
    return if qty.nil? || !qty.is_a?(Numeric) || qty <= 0

    stock = @inventory.find { |i| i[:name] == label }
    if stock
      stock[:quantity] += qty.to_i
    else
      @inventory << { name: label, price: 1.25, quantity: qty.to_i }
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity] > 0 }
  end
end