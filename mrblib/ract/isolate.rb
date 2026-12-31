module Ract
  # Gives a `go` block a frozen copy of what it reads: local variables and self.
  #
  # In place of Ract's own file of this name, which it follows. That one asks the compiler of CRuby whether the block uses
  # self, and reads errors with regular expressions, which picoruby-ractor has in the main Ractor only.
  module Isolate
    class << self
      def call(block)
        raise ArgumentError, 'go: pass a block, as in go { work(10) }' unless block

        capture(block, owner(block))
      end

      def copy(value, label)
        Ractor.make_shareable(value, copy: true)
      rescue Ractor::Error, TypeError => e
        raise IsolationError, "go: cannot copy #{label} into the block: #{e.message}"
      end

      private

      def owner(block)
        receiver = block.binding.receiver

        return receiver if Ractor.shareable?(receiver)

        copy(receiver, "self (#{receiver.class})") if block.uses_self?
      end

      # Ruby names one variable that it cannot share at a time, so each retry copies one more.
      def capture(block, owner)
        scope = block.binding
        copies = {}

        begin
          swap(scope, copies) { Ractor.shareable_proc(self: owner, &block) }
        rescue Ractor::IsolationError => e
          name = blocked_by(e.message, copies)
          copies[name] = copy(scope.local_variable_get(name), "`#{name}`")
          retry
        end
      end

      # Another thread that reads the variable now would get the frozen copy, so none runs before the originals are back.
      def swap(scope, copies)
        originals = copies.to_h { |name, _| [name, scope.local_variable_get(name)] }

        without_others do
          copies.each { |name, value| scope.local_variable_set(name, value) }
          yield
        ensure
          originals.each { |name, value| scope.local_variable_set(name, value) }
        end
      end

      # PicoRuby's threads are Tasks, of which the most urgent runs. A Ractor other than the main one has no others.
      def without_others
        return yield unless Ractor.main?

        task = ::Task.current
        priority = task.priority
        task.priority = 0
        yield
      ensure
        if priority
          task.priority = priority
          ::Thread.pass # after a change of priority the scheduler does not come back to the others by itself
        end
      end

      # The message ends with "from variable 'name'" or with "outer variable 'name' may be reassigned."
      def blocked_by(message, copies)
        _, found, rest = message.rpartition("variable '")
        name = rest.partition("'").first
        raise IsolationError, "go: #{message}" if found.empty? || copies.key?(name.to_sym)
        raise IsolationError, "go: `#{name}` changes after it is set. Copy it first: value = #{name}" if message.end_with?('reassigned.')

        name.to_sym
      end
    end
  end
end
