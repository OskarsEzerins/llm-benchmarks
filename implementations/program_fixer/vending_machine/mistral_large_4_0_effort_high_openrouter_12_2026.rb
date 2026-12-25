class VendingMachine
  attr_reader :balance

  def initialize(items = nil)
    @inventory = items.is_a?(Array) ? items : []
    @balance = 0.0
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric) && amount.real? && amount.finite? && amount > 0
    @balance += amount.to_f
  end

  def return_change
    change = @balance
    @balance = 0.0
    change
  end

  def select_item(name)
    return 'Item not found' if name.nil? || name.to_s.empty?

    item = @inventory.find { |i| i.is_a?(Hash) && i[:name] == name }
    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity].to_i <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price].to_f

    @balance -= item[:price].to_f
    item[:quantity] = item[:quantity].to_i - 1
    "Dispensed #{name}"
  end

  def check_stock(name)
    return 0 if name.nil? || name.to_s.empty?

    item = @inventory.find { |i| i.is_a?(Hash) && i[:name] == name }
    item ? item[:quantity].to_i : 0
  end

  def restock(name, quantity)
    return false unless name.is_a?(String) && !name.empty?
    return false unless quantity.is_a?(Numeric) && quantity.real? && quantity.finite? && quantity > 0
    return false unless quantity.is_a?(Integer) || quantity == quantity.to_i

    qty = quantity.to_i
    item = @inventory.find { |i| i.is_a?(Hash) && i[:name] == name }

    if item
      item[:quantity] = item[:quantity].to_i + qty
    else
      @inventory << { name: name, price: 1.25, quantity: qty }
    end

    true
  end

  def get_available_items
    @inventory.select { |i| i.is_a?(Hash) && i[:quantity].to_i > 0 }
  end
end