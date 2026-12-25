class VendingMachine
  attr_reader :balance, :inventory

  def initialize(items = nil)
    @inventory = []
    if items.is_a?(Array)
      items.each do |item|
        next unless item.is_a?(Hash)
        normalized = item.dup
        normalized[:quantity] = (normalized[:quantity] || 0).to_i
        normalized[:price] = (normalized[:price] || 0).to_f
        @inventory << normalized
      end
    end
    @balance = 0.0
  end

  def insert_money(amount)
    return unless amount.is_a?(Numeric)
    return unless amount > 0
    f = amount.to_f
    return unless f.finite?
    @balance += f
  end

  def select_item(label)
    return "Item not found" if label.nil? || (label.respond_to?(:empty?) && label.empty?)

    item = @inventory.find { |i| i[:name] == label }
    return "Item not found" if item.nil?
    return "Item out of stock" if (item[:quantity] || 0).to_i <= 0
    return "Insufficient funds. Please insert more money." if @balance < (item[:price] || 0).to_f

    @balance -= (item[:price] || 0).to_f
    @balance = @balance.to_f
    item[:quantity] = (item[:quantity] || 0).to_i - 1
    "Dispensed #{label}"
  end

  def return_change
    change = @balance.to_f
    @balance = 0.0
    change
  end

  def check_stock(label)
    return 0 if label.nil? || (label.respond_to?(:empty?) && label.empty?)
    item = @inventory.find { |i| i[:name] == label }
    item ? (item[:quantity] || 0).to_i : 0
  end

  def restock(label, qty)
    return if label.nil? || (label.respond_to?(:empty?) && label.empty?)
    return unless qty.is_a?(Numeric)
    return unless qty > 0

    qty_int = qty.to_i
    return if qty_int <= 0

    stock = @inventory.find { |i| i[:name] == label }
    if stock
      stock[:quantity] = (stock[:quantity] || 0).to_i + qty_int
    else
      @inventory << { name: label, price: 1.25, quantity: qty_int }
    end
  end

  def get_available_items
    @inventory.select { |i| (i[:quantity] || 0).to_i > 0 }
  end
end