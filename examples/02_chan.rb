# 3つの係で仕事を分け、できた物から受け取る。時間切れになったら、そこでやめる
require 'ract'

jobs = Ract.make(:chan, 10)
results = Ract.make(:chan, 10)

3.times do
  Ract.go do
    jobs.each { |word| results << [word, word.reverse] }   # jobsが閉じて空になると終わる
  end
end

words = %w[stressed drawer diaper lager]
words.each { |word| jobs << word }
jobs.close

found = {}
until found.size == words.size
  case Ract.select(results, after: 5)
  in [^results, [word, reversed]] then found[word] = reversed
  in :timeout                     then break
  end
end
p found.sort   # => [["diaper", "repaid"], ["drawer", "reward"], ["lager", "regal"], ["stressed", "desserts"]]
