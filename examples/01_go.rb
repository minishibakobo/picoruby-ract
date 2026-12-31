# Reads the logs of a week at the same time, and tells the busiest hour of each day
require 'ract'

class AccessLog
  include Ract::Async

  def initialize(folder, days)
    @folder = folder
    @days = days
  end

  def busiest_hours = Ract.all(@days.map { |day| go { [day, busiest(day)] } }).to_h

  private

  # Lines such as "09:41 /cart"
  def busiest(day)
    hours = File.foreach("#{@folder}/#{day}.log").map { |line| line.split(':').first.to_i }
    hours.tally.max_by { |_hour, requests| requests }.first
  end
end

DAYS = %w[mon tue wed thu fri sat sun]
DAYS.each_with_index { |day, i| File.write("#{day}.log", "08:15 /\n#{12 + i}:02 /cart\n#{12 + i}:40 /pay\n") }
p AccessLog.new('.', DAYS).busiest_hours.values   # => [12, 13, 14, 15, 16, 17, 18]
DAYS.each { |day| File.delete("#{day}.log") }
