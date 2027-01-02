# ruby test/untouched.rb PICORUBY TARGET: whether the gems here leave PicoRuby and mruby as they are, seen in what the
# build left. Fails when
#   - a file that git knows in PicoRuby, or in a submodule, is changed
#   - a function that our C defines is defined elsewhere in the build too, or one is there for the --wrap of a linker
#   - our C was compiled with mruby/internal.h, or other C with a header of ours
require 'open3'
pico = File.realpath(ARGV[0])
build = "#{pico}/build/#{ARGV[1]}"
here = File.realpath("#{__dir__}/..")

def out(*command)
  text, status = Open3.capture2e(*command)
  abort "#{command.join(' ')}: #{text}" unless status.success?
  text
end

list = 'git status --porcelain --untracked-files=no --ignore-submodules=none'
wrong = out('sh', '-c', "cd '#{pico}' && #{list} && git submodule foreach --quiet --recursive '#{list}'").lines.map { |l| "changed: #{l.strip}" }

objects = Dir["#{build}/**/*.o"]
mine, rest = objects.partition { |file| file =~ %r{/picoruby-(ract|ract-global|ract-process|proc-self)/} }
abort "no objects of these gems in #{build}" if mine.empty?
symbols = ->(file) { out('nm', '-g', file).lines.map(&:split).select { |w| w[-2] =~ /\A[TDBRSVW]\z/ }.map(&:last) }
owner = rest.each_with_object({}) { |file, all| symbols[file].each { |name| all[name] = file } }
mine.each { |file| (symbols[file] & owner.keys).each { |name| wrong << "#{name} is in #{file} and in #{owner[name]}" } }
objects.each { |file| wrong << "#{file} has a function for --wrap" if mine.include?(file) && out('nm', file) =~ / _{1,3}(wrap|real)_/ }

objects.each do |file|
  record = file.sub(/\.o\z/, '.d')
  next unless File.file?(record)

  headers = File.read(record).scan(/\S+\.h\b/)
  ours = headers.map { |h| File.expand_path(h, "#{pico}/build") }.select { |h| h.start_with?("#{here}/") }
  wrong << "#{file} was compiled with mruby/internal.h" if mine.include?(file) && headers.grep(%r{mruby/internal\.h\z}).any?
  wrong << "#{file} was compiled with #{ours.first}" if !mine.include?(file) && ours.any?
end

puts wrong.uniq.first(40)
puts "#{ARGV[1]}: #{mine.size} objects of these gems among #{objects.size}: PicoRuby and mruby #{wrong.empty? ? 'are as they are' : 'are not as they are'}"
exit wrong.empty?
