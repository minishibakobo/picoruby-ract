# PICORUBY and RACTOR are checkouts of PicoRuby and of picoruby-ractor (beside this one if not given), CRUBY a CRuby 4.1,
# and RACT the Ract to build with, in place of the gem
require_relative 'ract_gem'

ENV['RACT'] = File.expand_path(ENV['RACT']) if ENV['RACT']
PICORUBY = File.expand_path(ENV.fetch('PICORUBY', '../picoruby'), __dir__)
CRUBY = ENV.fetch('CRUBY', 'ruby')

def build(name, **env)
  sh({ 'RACT_TARGET' => name, 'MRUBY_CONFIG' => "#{__dir__}/build_config/host.rb", **env }, 'rake', 'all', chdir: PICORUBY)
  "#{PICORUBY}/build/#{name}/bin/picoruby"
end

def tests(name, **env)
  pico = build(name, **env)
  sh 'ruby', 'test/untouched.rb', PICORUBY, name
  sh({ 'RUBY' => pico }, pico, 'test/run.rb', 'test', 'gems/picoruby-proc-self/test')
end

task(:default) { sh 'rake', '-T', verbose: false }

desc 'Builds what changed and runs the tests'
task(:test) { tests 'ract' }

desc 'The same programs on CRuby and here (with RACT=a checkout of Ract, the examples of its documents too)'
task :compat do
  pico = build('ract')
  sh 'ruby', 'compat/compare.rb', CRUBY, pico, RactGem.lib("#{PICORUBY}/build/repos/ract")
end

desc 'The tests under AddressSanitizer and UndefinedBehaviorSanitizer, after a change of the C code'
task :asan do
  ENV['ASAN_OPTIONS'] = 'detect_leaks=0'
  tests 'ract-asan', 'RACT_SANITIZE' => 'address,undefined'
end

desc 'How long go and channels take, and the memory, in ROUNDS (5) runs (Linux)'
task(:bench) { sh 'ruby', 'bench/compare.rb', ENV.fetch('ROUNDS', '5'), "ract=#{build('ract')}" }
