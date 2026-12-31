# 待つ仕事を、重ねて待つ
require 'ract'

class Shipping
  include Ract::Async

  PRICES = { 'north' => 900, 'south' => 750, 'west' => 820 }

  def cheapest = Ract.all(PRICES.keys.map { |company| quote(company) }).min_by(&:last)

  async def quote(company)
    sleep 0.2   # 問い合わせの代わり
    [company, PRICES[company]]
  end
end

started = Time.now
p Shipping.new.cheapest             # => ["south", 750]
p((Time.now - started) < 0.5)      # => true。3件で0.6秒ではなく、約0.2秒
