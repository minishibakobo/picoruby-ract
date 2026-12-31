# RUBY=PICORUBY PICORUBY test/run.rb DIRECTORY ...: the tests of the gems, each class in a process of its own
require 'picotest'

failed = ARGV.sum { |tests| Picotest::Runner.new(tests).run }
exit(failed == 0)
