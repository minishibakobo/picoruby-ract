MRuby::Gem::Specification.new('picoruby-proc-self') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'ProcSelf.used_by?: whether a block needs its self'
  spec.require_name = 'proc-self'

  # Its C keeps nothing of a VM in static variables: picoruby-ractor may have it in its Ractors
  def spec.ractor_safe? = true
end
