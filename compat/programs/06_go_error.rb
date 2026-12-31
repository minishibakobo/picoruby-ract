require 'ract'
$stderr.reopen('/dev/null') rescue nil
t = Ract.go { raise ArgumentError, 'no' }
begin; t.value; rescue ArgumentError => e; p e.class, e.message; end
