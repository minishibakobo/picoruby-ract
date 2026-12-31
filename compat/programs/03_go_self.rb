require 'ract'
class Prices
  include Ract::Async
  def initialize(tax) = @tax = tax
  def total(prices)
    pieces = prices.each_slice(1_000).map { |piece| go { piece.sum { |price| with_tax(price) } } }
    Ract.all(pieces).sum
  end
  private
  def with_tax(price) = price * @tax
end
p Prices.new(2).total((1..5_000).to_a)
