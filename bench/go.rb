# PICORUBY bench/go.rb: how long `go` and channels take (microseconds each), and the memory of the process (KB)
require 'ract'

def each_us(name, n)
  GC.start
  started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  yield n
  puts "#{name} #{((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1_000_000 / n).round(2)}"
end

def memory(name, key)
  file = key == 'Pss' ? '/proc/self/smaps_rollup' : '/proc/self/status'
  line = File.read(file).split("\n").find { |l| l.start_with?("#{key}:") }
  puts "#{name} #{line.split[1]}"
end

class Holder
  include Ract::Async
  def initialize(rows) = @rows = Array.new(rows) { |i| [i, "row #{i}"] }
  def with_self(n) = n.times { go { @rows.size }.value }
  def without_self(n) = n.times { |i| go { i }.value }
end

each_us('go_main', 100) { |n| n.times { |i| Ract.go { i }.value } }
each_us('go_main_at_once', 100) { |n| Ract.all(Array.new(n) { |i| Ract.go { i } }) }
each_us('go_in_go', 5000) { |n| Ract.go { n.times { |i| Ract.go { i }.value } }.value }
small = Holder.new(10)
large = Holder.new(20_000)
each_us('go_with_self_small', 50) { |n| small.with_self(n) }
each_us('go_with_self_large', 10) { |n| large.with_self(n) }
each_us('go_without_self_large', 50) { |n| large.without_self(n) }
each_us('chan_main', 3000) { |n| ch = Ract.make(:chan, 16); n.times { |i| ch << i; ch.take } }
each_us('chan_between', 10_000) do |n|
  ch = Ract.make(:chan, 64)
  Ract.go { n.times { |i| ch << i }; ch.close }
  Ract.go { sum = 0; ch.each { |i| sum += i }; sum }.value
end
each_us('context', 1000) { |n| n.times { Ract.context(timeout: 10) { |c| c.check } } }
small = large = nil
GC.start
memory('ram_max_kb', 'VmHWM')
memory('ram_left_kb', 'Pss')
