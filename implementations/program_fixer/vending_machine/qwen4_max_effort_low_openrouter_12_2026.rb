class VendingMachine
  attr_reader :balance, :inventory

  def initialize(items = nil)
    @balance   = 0.0
    @inventory = []

    return unless items.is_a?(Array)

    items.each do |item|
      next unless item.is_a?(Hash)

      normalized = {}
      item.each do |key, value|
        begin
          normalized[key.to_s.to_sym] = value
        rescue StandardError
          next
        end
      end

      name = normalized[:name]
      next if name.nil? || name.to_s.strip.empty?

      @inventory << {
        name:     name,
        price:    normalize_price(normalized[:price]),
        quantity: normalize_quantity(normalized[:quantity])
      }
    end
  end

  def insert_money(amount)
    return @balance unless amount.is_a?(Numeric)

    value = amount.to_f
    return @balance unless value.finite? && value > 0

    @balance = (@balance + value).round(2)
  end

  def return_change
    change   = @balance.to_f
    @balance = 0.0
    change
  end

  def select_item(name)
    return 'Item not found' if name.nil? || name.to_s.strip.empty?

    item = @inventory.find { |i| i[:name] == name }

    return 'Item not found' if item.nil?
    return 'Item out of stock' if item[:quantity].to_i <= 0
    return 'Insufficient funds. Please insert more money.' if @balance < item[:price]

    @balance        = (@balance - item[:price].to_f).round(2)
    @balance        = 0.0 if @balance < 0
    item[:quantity] = item[:quantity].to_i - 1

    "Dispensed #{name}"
  end

  def check_stock(name)
    return 0 if name.nil? || name.to_s.strip.empty?

    item = @inventory.find { |i| i[:name] == name }
    item ? item[:quantity].to_i : 0
  end

  def restock(name, quantity = nil)
    return nil if name.nil? || name.to_s.strip.empty?
    return nil unless quantity.is_a?(Integer) && quantity > 0

    item = @inventory.find { |i| i[:name] == name }

    if item
      item[:quantity] = item[:quantity].to_i + quantity
      item[:quantity]
    else
      @inventory << { name: name, price: 1.25, quantity: quantity }
      quantity
    end
  end

  def get_available_items
    @inventory.select { |i| i[:quantity].to_i > 0 }
  end

  private

  def normalize_price(value)
    if value.is_a?(Numeric) && value.to_f.finite? && value.to_f >= 0
      value.to_f.round(2)
    else
      1.25
    end
  end

  def normalize_quantity(value)
    case value
    when Integer
      value < 0 ? 0 : value
    when Numeric
      value.to_f.finite? && value > 0 ? value.to_i : 0
    else
      0
    end
  end
end