require 'ract'
c = Ract.make(:chan, 3)
3.times { |i| c << i }
p c.len, c.take, c.receive
c.close
p c.each.to_a, c.receive, c.take
begin; c << 1; rescue Ract::Closed => e; p e.message; end
begin; c.close; rescue Ract::Closed => e; p e.message; end
