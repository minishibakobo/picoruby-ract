require 'ract'
module Tally
  extend Ract::Async

  def self.of(paths) = Ract.all(paths.map { |path| go { [path, File.readlines(path, chomp: true).tally] } }).to_h
end
File.write('a.txt', "x\ny\nx\n")
File.write('b.txt', "z\n" * 3)
p Tally.of(%w[a.txt b.txt])
