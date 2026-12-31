require 'ract'
class Shipping
  include Ract::Async
  TIMES = { 'correios' => 0.03, 'jadlog' => 0.02, 'loggi' => 0.01 }.freeze
  def quotes = Ract.all(TIMES.keys.map { |carrier| quote(carrier) })
  async def quote(carrier)
    sleep TIMES[carrier]
    "#{carrier}: ok"
  end
  async def self.make(a, b: 2) = [a, b]
  private async def secret = 1
end
puts Shipping.new.quotes
p Shipping.make(1, b: 3).value
p Shipping.new.quote('loggi')
begin; Shipping.new.secret; rescue NoMethodError => e; p e.class; end
