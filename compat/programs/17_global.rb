require 'ract/global'
async def hi(n) = "hi #{n}"
p hi('a').value
x = 3
p go { x * 2 }.value
class Foo; def r = go { 5 }; end
p Foo.new.r.value
