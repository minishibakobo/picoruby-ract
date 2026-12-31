require 'ract'
io = File.open('/dev/null')
begin; Ract.go { io.gets }; rescue Ract::IsolationError => e; p e.class; end
i = 0
i += 1
begin; Ract.go { i }; p :no_error; rescue Ract::IsolationError => e; p e.class; end
i += 1
begin; Ract.go; rescue ArgumentError => e; p e.message; end
list = [3, 1, 2]
begin; Ract.go { list.sort! }.value; rescue FrozenError => e; p e.class; end
