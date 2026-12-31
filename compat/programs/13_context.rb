require 'ract'
ctx = Ract.context(timeout: 0.05)
begin; ctx.sleep(2); rescue Ract::DeadlineExceeded => e; p e.message; end
ctx = Ract.context(values: { user: 1 })
kid = ctx.with(values: { b: 2 })
p kid[:user], kid[:b], kid.canceled?
ctx.cancel
p kid.canceled?, kid.error.class
begin; ctx.check; rescue Ract::Canceled => e; p e.message; end
