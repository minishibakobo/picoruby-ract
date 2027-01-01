# The two methods of Process that Ract asks, for a board: mruby-process needs an operating system. picoruby-ract brings it.
MRuby::Gem::Specification.new('picoruby-ract-process') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Process.pid and Process.clock_gettime without an operating system'
  spec.require_name = 'ract-process'
  spec.add_dependency 'picoruby-ractor'

  # Its C keeps nothing of a VM in static variables
  def spec.ractor_safe? = true
end
