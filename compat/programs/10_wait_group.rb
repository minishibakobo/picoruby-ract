require 'ract'
$stderr.reopen('/dev/null') rescue nil
c = Ract.make(:chan, 10)
wg = Ract.make(:wait_group)
5.times { |i| wg.go { c << i * 2 } }
wg.wait; c.close
p c.each.to_a.sort
wg = Ract.make(:wait_group)
wg.go { raise IOError, 'bad' }
begin; wg.wait; rescue IOError => e; p e.message; end
begin; wg.done; rescue Ract::Error => e; p e.message; end
