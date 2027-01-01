require 'ract'
[0.01, 0, 1r / 100, -1].each do |seconds|
  Ract.context(timeout: seconds).sleep(5)
rescue => e
  p e.class
end
p Ract.context(timeout: Float::INFINITY).remaining
[Float::NAN, '1', :a].each do |seconds|
  Ract.context(timeout: seconds)
rescue => e
  p e.class, e.message
end
p Ract.go { Ract.context(timeout: 0.0 / 0.0) rescue $!.message }.value
