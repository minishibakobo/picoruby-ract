# PicoRuby on this machine with Ract. RACTOR is a checkout of picoruby-ractor (../picoruby-ractor if not given).
#
# RACT_SANITIZE=address,undefined   for a change of the C code
MRuby::Build.new(ENV.fetch('RACT_TARGET', 'ract')) do |conf|
  here = File.expand_path('..', __dir__)
  ractor = File.expand_path(ENV.fetch('RACTOR', '../picoruby-ractor'), here)
  sanitize = ENV['RACT_SANITIZE']

  conf.toolchain :gcc
  conf.cc.defines << 'PICORB_PLATFORM_POSIX' << 'MRB_TICK_UNIT=4' << 'MRB_TIMESLICE_TICK_COUNT=3' << 'MRB_UTF8_STRING'
  conf.cc.defines << 'MRB_INT64' << 'MRB_NO_BOXING'
  [conf.cc, conf.linker].each { |tool| tool.flags << "-fsanitize=#{sanitize}" } if sanitize
  conf.picoruby(alloc_estalloc: false)
  if sanitize
    conf.cc.flags << '-g' << '-O1'
    conf.linker.flags.delete('-s')
  end

  %w[mruby-posix minimum core stdlib].each { |name| conf.gembox name }

  conf.gem(gemdir: "#{ractor}/gems/picoruby-ractor") do |g|
    g.ractor gems: %w[mruby-binding mruby-proc-binding mruby-objectspace-finalizer mruby-objectspace-weakmap]
  end
  conf.gem gemdir: here

  conf.gem core: 'picoruby-picotest' # for the tests
end
