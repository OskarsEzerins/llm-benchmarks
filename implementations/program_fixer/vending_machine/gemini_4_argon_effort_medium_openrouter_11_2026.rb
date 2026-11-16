class VendingMachine
  attr_reader :balance, :inventory

  def initialize(items = nil)
    @inventory = if items.is_a?(Array)
                   items.select do |item|
                     item.is_a?(Hash) && item[:name].is_a?(String) && !item[:name].empty? &&
                       item[:price].is_a?(Numeric) && item[:quantity].is_a?(Numeric)
                   end.map do |item|
                     {
                       name: item[:name],
                       price: item[:price].to_f,
                       quantity: item[:quantity].to_i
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

  def select_item(name)
    return "Item not found" if name.nil? || !name.is_a?(String) || name.empty?

    item = @inventory.find { |i| i[:name] == name }

    return "Item not found" if item.nil?
    return "Item out of stock" if item[:quantity] <= 0
    return "Insufficient funds. Please insert more money." if @balance < item[:price]

    @balance = (@balance - item[:price]).round(2)
    item[:quantity] -= 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def check_stock(name)
    return 0 if name.nil? || !name.is_a?(String) || name.empty?

    item = @inventory.find { |i| i[:name] == name }
    item ? item[:quantity].to_i : 0
  end

  def restock(name, quantity)
    return if name.nil? || !name.is_a?(String) || name.empty?
    return unless quantity.is_a?(Numeric) && quantity > 0

    item = @inventory.find { |i| i[:name] == name }
    if item
      item[:quantity] += quantity.to_i
    else
      @inventory << { name: name, price: 1.25, quantity: quantity.to_i }
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity] > 0 }
  end
end