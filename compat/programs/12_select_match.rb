require 'ract'
a = Ract.make(:chan); b = Ract.make(:chan, 1)
b << 7
case Ract.select(a, b)
in [^a, v] then p [:a, v]
in [^b, v] then p [:b, v]
end
p Ract.select(a, after: 0.05), Ract.select(a, default: true)
case Ract.select([b, 5])
in {chan:, value:, ok:} then p value
end
