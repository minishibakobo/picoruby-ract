require_relative 'ract_gem'

MRuby::Gem::Specification.new('picoruby-ract') do |spec|
  spec.license = 'MIT'
  spec.authors = ['Thadeu Esteves Jr', 'bash0C7']
  spec.summary = 'Go in Ruby: Ract on the Ractors of picoruby-ractor'

  unless build.gems.any? { |g| g.name == 'picoruby-ractor' }
    raise 'picoruby-ract runs on picoruby-ractor: add a conf.gem for picoruby-ractor to the build config'
  end
  spec.add_dependency 'picoruby-ractor'
  spec.add_dependency 'picoruby-require'
  spec.add_dependency 'picoruby-regexp'
  spec.add_dependency 'picoruby-time'
  spec.add_dependency 'picoruby-proc-self', gemdir: "#{dir}/gems/picoruby-proc-self"
  spec.add_dependency 'picoruby-ract-global', gemdir: "#{dir}/gems/picoruby-ract-global"
  # With those that these gems of mruby need in turn: they look for them in mruby's directory, which is not PicoRuby's
  %w[mruby-array-ext mruby-binding mruby-compar-ext mruby-data mruby-enum-ext mruby-enumerator mruby-eval
     mruby-exception-ext mruby-exit mruby-fiber mruby-hash-ext mruby-kernel-ext mruby-metaprog mruby-numeric-ext
     mruby-object-ext mruby-objectspace-finalizer mruby-objectspace-weakmap mruby-proc-binding mruby-proc-ext
     mruby-process mruby-random mruby-signal mruby-struct mruby-task-thread mruby-toplevel-ext].each do |name|
    spec.add_dependency name, gemdir: "#{MRUBY_ROOT}/mrbgems/picoruby-mruby/lib/mruby/mrbgems/#{name}"
  end

  # Ract uses these inside Ractors too. Their C keeps nothing of a VM in static variables.
  spec.build_settings do
    %w[mruby-binding mruby-proc-binding mruby-objectspace-finalizer mruby-objectspace-weakmap].each do |name|
      gem = build.gems[name]
      def gem.ractor_safe? = true
    end
  end

  # Ract's own files, in the order in which ract.rb requires them. A file of the same name in mrblib/ goes in place of one.
  ract = RactGem.lib(build.gem_clone_dir)
  names = File.read("#{ract}/ract.rb").scan(/^require '(ract\/[^']+)'$/).flatten << 'ract'
  files = names.map { |name| ["#{dir}/mrblib/#{name}.rb", "#{ract}/#{name}.rb"].find { |file| File.exist?(file) } }
  spec.rbfiles = (Dir["#{dir}/mrblib/**/*.rb"].sort - files) + files
  # `require 'ract'` puts them all in at once, so each `require` in them has nothing left to do
  spec.lazy_init = true
  spec.require_name = 'ract'
  spec.require_features = names - ['ract']
end
