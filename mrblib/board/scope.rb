# Only in a build for a board. When a task ends with an error, Ract asks whether that was a SystemExit, and says it with
# `warn`. A board has neither: mruby-exit and mruby-io bring them, and both need an operating system. Without these two the
# caller would get a NameError in place of the error of the task.
module Ract
  # Nobody raises it: `exit` does nothing on a board
  class SystemExit < Exception; end

  module Scope
    def self.warn(message) = $stderr.puts(message)
    private_class_method :warn
  end

  private_constant :SystemExit
end
