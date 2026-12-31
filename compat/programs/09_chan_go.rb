require 'ract'
jobs = Ract.make(:chan, 10); out = Ract.make(:chan)
ws = 3.times.map { Ract.go { jobs.each { |n| out << n * n }; nil } }
10.times { |i| jobs << i }
jobs.close
r = 10.times.map { out.take }
Ract.all(ws)
p r.sort
