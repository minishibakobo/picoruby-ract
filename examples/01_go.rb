# 12か月分の売上を、同時に集計する
require 'ract'

class SalesReport
  include Ract::Async

  def initialize(folder) = @folder = folder

  def by_month = Ract.all((1..12).map { |month| go { total(month) } })

  def total(month)
    File.foreach("#{@folder}/#{month}.csv").sum do |line|
      _item, quantity, price = line.split(',')
      quantity.to_i * price.to_i
    end
  end
end

(1..12).each { |month| File.write("#{month}.csv", "note,#{month},200\npen,#{month * 3},100\n") }
p SalesReport.new('.').by_month   # => [500, 1000, 1500, 2000, 2500, 3000, 3500, 4000, 4500, 5000, 5500, 6000]
(1..12).each { |month| File.delete("#{month}.csv") }
