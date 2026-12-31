# Three workers share the jobs, and each answer is used as soon as it is there. After 5 seconds without one it gives up
require 'ract'

jobs = Ract.make(:chan, 8)
answers = Ract.make(:chan, 8)

3.times do
  Ract.go do
    jobs.each { |word| answers << [word, word.reverse] }   # ends when jobs is closed and empty
  end
end

words = %w[stressed drawer diaper lager]
words.each { |word| jobs << word }
jobs.close

found = {}
until found.size == words.size
  case Ract.select(answers, after: 5)
  in [^answers, [word, reversed]] then found[word] = reversed
  in :timeout                     then break
  end
end
p found.sort   # => [["diaper", "repaid"], ["drawer", "reward"], ["lager", "regal"], ["stressed", "desserts"]]
