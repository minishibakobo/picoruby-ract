require 'ract'
queue = [4, 5]
count = Ract.go { [queue.frozen?, queue.sum] }
queue.push(6)
p count.value, queue, queue.frozen?
