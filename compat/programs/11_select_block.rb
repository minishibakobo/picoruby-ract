require 'ract'
a = Ract.make(:chan); b = Ract.make(:chan, 1)
b << 7
p(Ract.select { |s| s.take(a) { |v| [:a, v] }; s.take(b) { |v| [:b, v] } })
p(Ract.select { |s| s.take(a) { |v| [:a, v] }; s.default { :none } })
p(Ract.select { |s| s.take(a) { |v| [:a, v] }; s.after(0.05) { :late } })
p(Ract.select { |s| s.put(b, 9) { :sent } }); p b.take
