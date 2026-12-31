require 'ract'
class Rounds
  include Ract::Async

  def initialize(step) = @step = step
  def climb(from) = [from, 2 * from].map { |n| go { up(n) + @step } }.map(&:value)

  private

  def up(n) = n + @step
end
p Rounds.new(100).climb(7)
p Rounds.new([1]).climb([2]) rescue p $!.class
