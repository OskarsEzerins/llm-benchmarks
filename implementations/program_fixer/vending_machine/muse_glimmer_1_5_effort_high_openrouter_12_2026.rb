class VendingMachine
  attr_reader :balance, :inventory

  def initialize(items = nil)
    @inventory = []
    if items.is_a?(Array)
      items.each do |item|
        next unless item.is_a?(Hash)
        name = item.key?(:name) ? item[:name] : item["name"]
        next if name.nil? || (name.is_a?(String) && name.empty?)
        price_raw = item.key?(:price) ? item[:price] : item["price"]
        quantity_raw = item.key?(:quantity) ? item[:quantity] : item["quantity"]
        price = price_raw.is_a?(Numeric) ? price_raw.to_f : 0.0
        quantity = quantity_raw.is_a?(Numeric) ? quantity_raw.to_i : 0
        @inventory << { name: name, price: price.to_f, quantity: quantity.to_i }
      end
    end
    @balance = 0.0
  end

  def insert_money(amount = nil)
    return @balance unless amount.is_a?(Numeric)
    return @balance unless amount > 0
    return @balance if amount.is_a?(Float) && !amount.finite?
    @balance = (@balance.to_f + amount.to_f).round(2).to_f
    @balance
  end

  def select_item(name = nil)
    return "Item not found" if name.nil? || (name.is_a?(String) && name.empty?)
    item = @inventory.find { |i| i[:name] == name }
    return "Item not found" if item.nil?
    return "Item out of stock" if item[:quantity].to_i <= 0
    return "Insufficient funds. Please insert more money." if @balance.to_f < item[:price].to_f
    @balance = (@balance.to_f - item[:price].to_f).round(2).to_f
    item[:quantity] = item[:quantity].to_i - 1
    "Dispensed #{name}"
  end

  def return_change
    change = @balance.to_f
    @balance = 0.0
    change
  end

  def check_stock(name = nil)
    return 0 if name.nil? || (name.is_a?(String) && name.empty?)
    item = @inventory.find { |i| i[:name] == name }
    return 0 if item.nil?
    item[:quantity].to_i
  end

  def restock(name = nil, quantity = nil)
    return if name.nil? || (name.is_a?(String) && name.empty?)
    return unless quantity.is_a?(Numeric)
    return unless quantity > 0
    return if quantity.is_a?(Float) && !quantity.finite?
    qty_int = quantity.to_i
    return if qty_int <= 0
    existing = @inventory.find { |i| i[:name] == name }
    if existing
      existing[:quantity] = existing[:quantity].to_i + qty_int
    else
      @inventory << { name: name, price: 1.25, quantity: qty_int }
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity].to_i > 0 }
  end
end