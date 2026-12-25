class VendingMachine
  attr_reader :balance, :inventory

  def initialize(items = nil)
    @inventory = items.is_a?(Array) ? items.select { |i| i.is_a?(Hash) } : []
    @inventory.each do |item|
      item[:name] = item["name"] if !item.key?(:name) && item.key?("name")
      item[:price] = item["price"] if !item.key?(:price) && item.key?("price")
      item[:quantity] = item["quantity"] if !item.key?(:quantity) && item.key?("quantity")
      item[:price] = item[:price].to_f if item[:price].is_a?(Numeric)
      item[:quantity] = item[:quantity].to_i if item[:quantity].is_a?(Numeric)
    end
    @balance = 0.0
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric)
    begin
      return unless amount > 0
    rescue StandardError
      return
    end
    @balance += amount.to_f
  end

  def select_item(name)
    return "Item not found" if name.nil? || (name.respond_to?(:empty?) && name.empty?)
    item = @inventory.find { |i| i.is_a?(Hash) && i[:name] == name }
    return "Item not found" if item.nil?
    quantity = (item[:quantity] || 0).to_i
    return "Item out of stock" if quantity <= 0
    price = (item[:price] || 0).to_f
    return "Insufficient funds. Please insert more money." if @balance < price
    @balance -= price
    @balance = @balance.to_f
    item[:quantity] = quantity - 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance.to_f
    @balance = 0.0
    change
  end

  def check_stock(name)
    return 0 if name.nil? || (name.respond_to?(:empty?) && name.empty?)
    item = @inventory.find { |i| i.is_a?(Hash) && i[:name] == name }
    return 0 if item.nil?
    (item[:quantity] || 0).to_i
  end

  def restock(name, quantity)
    return if name.nil? || (name.respond_to?(:empty?) && name.empty?)
    return unless quantity.is_a?(Numeric)
    qty = quantity.to_i
    return if qty <= 0
    item = @inventory.find { |i| i.is_a?(Hash) && i[:name] == name }
    if item
      item[:quantity] = (item[:quantity] || 0).to_i + qty
    else
      @inventory << { name: name, price: 1.25, quantity: qty }
    end
  end

  def get_available_items
    @inventory.select { |i| i.is_a?(Hash) && (i[:quantity] || 0).to_i > 0 }
  end
end