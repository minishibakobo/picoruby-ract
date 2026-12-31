require 'ract'
def said = p((yield rescue [$!.class, $!.message]))
def kind = p((yield rescue $!.class))
null = File.open('/dev/null')
kind { Ract.go { null.read } }
turn = 0
turn += 1
said { Ract.go { turn } }
said { Ract.go }
kind { Ract.go { inner = 0; inner += 1; Ract.go { inner }.value }.value }
kind { Ract.go { inner = 0; inner += 1; begin; Ract.go { inner }; rescue Ract::IsolationError => e; raise IOError, e.message; end }.value }
fixed = %w[b a]
kind { Ract.go { fixed << 'c' }.value }
