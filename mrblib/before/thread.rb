module Ract
  # picoruby-ractor has Threads, and the Mutex between them, in the main Ractor only. Any other Ractor is one thread, and
  # Ract asks little of it. Ract's files find these two before those of Ruby, because they are inside Ract too.
  module Thread
    class << self
      def new(...) = ::Thread.new(...)
      def current = Ractor.main? ? ::Thread.current : self
      def report_on_exception = Ractor.main? ? ::Thread.report_on_exception : true
      # for a Ract newer than 1.1.0
      def handle_interrupt(modes, &) = Ractor.main? ? ::Thread.handle_interrupt(modes, &) : yield

      # What `current` answers in a Ractor other than the main one, where there is nobody to come before
      def [](key) = Ractor[key]

      def []=(key, value)
        Ractor[key] = value
      end

      def priority = 0
      def priority=(_) end
      def report_on_exception=(_) end
    end
  end

  module Mutex
    # Nobody else can be inside
    class Alone
      def synchronize = yield
    end

    def self.new = Ractor.main? ? ::Mutex.new : Alone.new
  end

  private_constant :Thread, :Mutex
end
