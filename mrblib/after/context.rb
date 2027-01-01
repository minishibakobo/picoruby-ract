# Ract asks the seconds of a timeout for real?, which is false for a Complex. Of PicoRuby's numbers only Complex answers it
# at all, so for the others its questions are asked here without that one. What raises is worded as Ract words it.
module Ract
  module ContextOnPicoRuby
    private

    def check_timeout(timeout)
      return super if !timeout.is_a?(Numeric) || timeout.respond_to?(:real?)

      seconds = timeout.to_f
      raise ArgumentError, "context: the timeout must be a number of seconds, got #{timeout.inspect}" if seconds.nan?

      timeout unless seconds.infinite? == 1 # never, as in Ract
    end
  end

  Context.prepend(ContextOnPicoRuby)
  private_constant :ContextOnPicoRuby
end
