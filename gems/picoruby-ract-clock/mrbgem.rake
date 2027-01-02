# The clock for Ract on a board: mruby-process, which has one elsewhere, needs an operating system. picoruby-ract brings it.
MRuby::Gem::Specification.new('picoruby-ract-clock') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'RactClock.now: a clock that only goes forward, without an operating system'
  spec.require_name = 'ract-clock'
  spec.add_dependency 'picoruby-ractor'

  # Its C keeps nothing of a VM in static variables: picoruby-ractor may have it in its Ractors
  def spec.ractor_safe? = true
end
