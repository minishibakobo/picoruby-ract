require 'ract'
t = Ract.go { sleep 0.5; 1 }
begin; Ract.all(t, timeout: 0.05); rescue Ract::TimeoutError => e; p e.class; end
begin; t.value(timeout: 0.05); rescue Ract::TimeoutError => e; p e.message; end
p t.value
p t.value
begin; Ract.all(1); rescue ArgumentError => e; p e.message; end
