# Ract's Isolate copies what a `go` block reads. Three things in it are CRuby's alone, and only they are done here:
#   - the compiler of CRuby tells whether the block uses self: here ProcSelf.used_by? does
#   - Thread#priority= keeps the other threads away: here they are Tasks, and that of the main Thread does not follow it
#   - it reads errors with a Regexp, which picoruby-ractor has in the main Ractor only
module Ract
  module IsolateOnPicoRuby
    def call(block)
      return super unless block # to raise

      receiver = block.binding.receiver
      if Ractor.shareable?(receiver)
        capture(block, receiver)
      else
        capture(block, ProcSelf.used_by?(block) ? copy(receiver, "self (#{receiver.class})") : nil)
      end
    end

    private

    # Of the Tasks the most urgent runs. A Ractor other than the main one has only this one.
    def swap(...)
      return super unless Ractor.main?

      task = ::Object.const_get(:Task).current # not by naming it, for the reason at Ract::Mutex
      usual = task.priority
      begin
        task.priority = 0
        super
      ensure
        task.priority = usual
        ::Thread.pass # after a change of priority the scheduler does not come back to the others by itself
      end
    end

    # The message ends with "from variable 'name'" or with "outer variable 'name' may be reassigned."
    def blocked_by(error, copies)
      return super if Ractor.main?

      name = error.message.split("variable '").last.split("'").first
      raise IsolationError, REASSIGNED_NAME.split('NAME', -1).join(name) if error.message.end_with?('reassigned.')
      raise IsolationError, "go: #{error.message}" if copies.key?(name.to_sym)

      name.to_sym
    end
  end

  Isolate.singleton_class.prepend(IsolateOnPicoRuby)

  # What Ract says of a variable that changes, asked of it here in the main Ractor
  REASSIGNED_NAME = begin
    Isolate.send(:blocked_by, StandardError.new("outer variable 'NAME' may be reassigned."), {})
  rescue IsolationError => e
    e.message.freeze
  end
  private_constant :IsolateOnPicoRuby, :REASSIGNED_NAME
end
