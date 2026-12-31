require 'ract'
ctx = Ract.context
t = Ract.go { n = 0; until ctx.canceled?; n += 1; sleep 0.01; end; :stopped }
sleep 0.05
ctx.cancel
p t.value
r = Ract.context(timeout: 5) { |c| c.canceled? }
p r
h = Ract.context
done = []
k = h.on_cancel { done << 1 }
h.cancel; k.wait
p done
