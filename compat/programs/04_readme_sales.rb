require 'ract'
class SalesReport
  include Ract::Async

  def initialize(folder) = @folder = folder

  def by_month
    Ract.all((1..12).map { |month| go { total(month) } })
  end

  def total(month)
    File.foreach("#{@folder}/#{month}.csv").sum do |line|
      _, quantity, price = line.split(',')
      quantity.to_i * price.to_f
    end
  end
end

12.times { |i| File.write("#{i + 1}.csv", "pen,#{i},1.5\nbook,2,#{i}.25\n") }
p SalesReport.new('.').by_month
