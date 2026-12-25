class VendingMachine
  def initialize(items = nil)
    @inventory = normalize_items(items)
    @balance   = 0.0
  end

  def balance
    @balance.to_f
  end

  def insert_money(amount)
    return @balance unless amount.is_a?(Numeric) && amount > 0
    @balance = @balance.to_f + amount.to_f
    @balance
  end

  def return_change
    change = @balance.to_f
    @balance = 0.0
    change
  end

  def select_item(label)
    return "Item not found" if label.nil? || label.to_s.strip.empty?

    item = find_item(label)
    return "Item not found" if item.nil?
    return "Item out of stock" if item[:quantity].to_i <= 0
    return "Insufficient funds. Please insert more money." if @balance.to_f < item[:price].to_f

    @balance = (@balance.to_f - item[:price].to_f).round(2)
    item[:quantity] = item[:quantity].to_i - 1
    "Dispensed #{label}"
  end

  def check_stock(label)
    return 0 if label.nil? || label.to_s.strip.empty?

    item = find_item(label)
    item ? item[:quantity].to_i : 0
  end

  def restock(label, qty)
    return @inventory if label.nil? || label.to_s.strip.empty?
    return @inventory unless qty.is_a?(Numeric) && qty.to_i > 0

    item = find_item(label)
    if item
      item[:quantity] = item[:quantity].to_i + qty.to_i
    else
      @inventory << { name: label.to_s, price: 1.25, quantity: qty.to_i }
    end
    @inventory
  end

  def get_available_items
    @inventory.select { |i| i.is_a?(Hash) && i[:quantity].to_i > 0 }
  end

  private

  def find_item(label)
    @inventory.find do |i|
      i.is_a?(Hash) && i[:name].to_s == label.to_s
    end
  end

  def normalize_items(items)
    return [] unless items.is_a?(Array)

    items.select { |i| i.is_a?(Hash) && !i[:name].to_s.empty? }.map do |i|
      {
        name: i[:name].to_s,
        price: i[:price].to_f,
        quantity: i[:quantity].to_i
      }
    end
  end
end