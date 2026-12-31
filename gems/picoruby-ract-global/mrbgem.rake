require_relative '../../ract_gem'

# `require 'ract/global'`: `go`, `ract`, `defer` and `async def` in every class. A gem of its own, because a build puts
# all of a gem in at once, and this has to wait until a program asks for it. picoruby-ract brings it.
MRuby::Gem::Specification.new('picoruby-ract-global') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
  spec.summary = 'Builds ract/global of Ract into PicoRuby'
  spec.require_name = 'ract/global'
  spec.lazy_init = true
  spec.rbfiles = ["#{RactGem.lib(build.gem_clone_dir)}/ract/global.rb"]
end
