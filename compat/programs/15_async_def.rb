require 'ract'
class Kettle
  include Ract::Async

  async def boil(seconds, cups: 1)
    sleep seconds
    "#{cups} after #{seconds}"
  end
  async def self.brand = :none
  private async def descale = :done
end
kettle = Kettle.new
p Ract.all(kettle.boil(0.03, cups: 2), kettle.boil(0.01))
p Kettle.brand.value, kettle.boil(0)
p((kettle.descale rescue $!.class))
