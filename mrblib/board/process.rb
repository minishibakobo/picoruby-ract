# Only in a build for a board, which has no processes and no Process. Ract asks it for two things: the number of the process,
# to see that it was forked, and a clock. Ract's files find this one because it is inside Ract, and nobody else sees it.
module Ract
  module Process
    CLOCK_MONOTONIC = 1

    def self.pid = 1 # nothing forks here
    def self.clock_gettime(_) = RactClock.now
  end

  private_constant :Process
end
