# ruby bench/compare.rb ROUNDS NAME=PICORUBY ...: bench/go.rb in each build, in turn, and the medians. The lowest and
# the highest are in parentheses. Linux only, because of the memory.
rounds = Integer(ARGV.shift)
builds = ARGV.map { |arg| arg.split('=', 2) }
found = Hash.new { |h, k| h[k] = Hash.new { |g, name| g[name] = [] } }
rounds.times do |round|
  builds.rotate(round).each do |name, pico|
    output = IO.popen([pico, "#{__dir__}/go.rb"], &:read)
    abort "#{name}: #{$?}\n#{output}" unless $?.success?
    output.each_line { |line| line.split.then { |key, value| found[key][name] << value.to_f } }
  end
end
puts "| | #{builds.map(&:first).join(' | ')} |", "|---#{'|---' * builds.size}|"
found.each do |key, by|
  puts "| #{key} | #{builds.map { |name, _| v = by[name].sort; "#{v[v.size / 2]} (#{v.first}–#{v.last})" }.join(' | ')} |"
end
