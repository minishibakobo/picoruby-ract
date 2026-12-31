require 'ract'
names = ['ana']
task = Ract.go { names.size }
names << 'bia'
p task.value, names.size
p Ract.go { names.frozen? }.value
