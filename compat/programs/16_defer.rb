require 'ract'
out = Ract.make(:chan, 5)
class A; include Ract::Async
  def run(out) = go { defer { out << :first }; defer { out << :second }; out << :work; nil }
end
A.new.run(out).value
out.close
p out.each.to_a
