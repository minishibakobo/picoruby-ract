require 'json'
require_relative 'ract_gem'

MRuby::Gem::Specification.new('picoruby-ract') do |spec|
  spec.license = 'MIT'
  spec.author  = 'bash0C7'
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
  gems = %w[mruby-array-ext mruby-binding mruby-compar-ext mruby-data mruby-enum-ext mruby-enumerator mruby-eval
     mruby-exception-ext mruby-fiber mruby-hash-ext mruby-kernel-ext mruby-metaprog mruby-numeric-ext
     mruby-object-ext mruby-objectspace-finalizer mruby-objectspace-weakmap mruby-proc-binding mruby-proc-ext
     mruby-random mruby-struct mruby-task-thread mruby-toplevel-ext]
  board = !build.posix?
  unless board
    gems += %w[mruby-exit mruby-process mruby-signal]
  else # a board has no processes and no signals, and its `exit` is that of picoruby-machine
    spec.add_dependency 'picoruby-ract-clock', gemdir: "#{dir}/gems/picoruby-ract-clock"
  end
  gems.each do |name|
    spec.add_dependency name, gemdir: "#{MRUBY_ROOT}/mrbgems/picoruby-mruby/lib/mruby/mrbgems/#{name}"
  end

  # Ract uses these inside Ractors too. Their C keeps nothing of a VM in static variables. Which gems a Ractor has is a
  # setting of picoruby-ractor, and it takes it from the build config alone; what it took is in the list that it writes.
  in_ractors = %w[mruby-binding mruby-proc-binding mruby-objectspace-finalizer mruby-objectspace-weakmap]
  list = "#{build.build_dir}/ractor_capabilities.json"
  file "#{build_dir}/gem_init.c" => "#{build_dir}/in_ractors"
  file "#{build_dir}/in_ractors" => [list, __FILE__] do |t|
    features = JSON.parse(File.read(list))['features']
    missing = in_ractors.reject { |name| features[name.delete_prefix('mruby-').tr('-', '_')] }
    raise <<~TEXT unless missing.empty?
      picoruby-ract: Ract needs #{missing.join(', ')} inside Ractors too. Say so where the build config names picoruby-ractor:
        conf.gem(gemdir: "/path/to/picoruby-ractor/gems/picoruby-ractor") do |g|
          g.ractor gems: %w[#{in_ractors.join(' ')}]
        end
    TEXT

    mkdir_p build_dir
    touch t.name
  end

  # Ract's own files as they are, in the order in which ract.rb requires them, between what they need and what opens them
  ract = RactGem.lib(build.gem_clone_dir)
  names = File.read("#{ract}/ract.rb").scan(/^require '(ract\/[^']+)'$/).flatten << 'ract'
  spec.rbfiles = [*Dir["#{dir}/mrblib/{before#{",board" if board}}/*.rb"].sort, *names.map { |name| "#{ract}/#{name}.rb" }, *Dir["#{dir}/mrblib/after/*.rb"].sort]
  # `require 'ract'` puts them all in at once, so each `require` in them has nothing left to do
  spec.lazy_init = true
  spec.require_name = 'ract'
  spec.require_features = names - ['ract']
end
