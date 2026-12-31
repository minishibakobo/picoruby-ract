# The same programs on CRuby, with Ract as it is, and on PicoRuby: what differs.
#
#   ruby compat/compare.rb CRUBY PICORUBY LIB
#
# LIB is the lib/ of the Ract that PICORUBY has. Where it is in a checkout of https://github.com/thadeu/ract, the examples
# of the documents there that say what they print run too, against what they say.
Encoding.default_external = 'UTF-8'
require 'open3'
require 'tmpdir'

cruby, pico, lib = ARGV
cruby = [cruby, '-W0', '-I', lib]
ract = File.dirname(lib)

programs = Dir["#{__dir__}/{../examples,programs}/*.rb"].sort.map { |file| [File.basename(file), File.read(file), nil] }
if File.directory?("#{ract}/docs")
  Dir["#{ract}/{README.md,docs/*.md}"].sort.each do |page|
    File.read(page).scan(/^```ruby\n(.*?)^```\n(?:\n```text\n(.*?)^```$)?/m) do |code, output|
      next unless output

      line = $~.pre_match.count("\n") + 2
      programs << ["#{File.basename(page)}:#{line}", "require 'ract'\n#{code}", output]
    end
  end
end

def run(command, code)
  Dir.mktmpdir do |dir|
    File.write("#{dir}/program.rb", code)
    output, error, status = Open3.capture3('timeout', '15', *command, 'program.rb', chdir: dir)
    error = 'no end after 15 seconds' if status.exitstatus == 124
    [output, error]
  end
end

work = Queue.new
programs.each { |program| work << program }
work.close
different = Queue.new
4.times.map do
  Thread.new do
    while (name, code, expected = work.pop)
      expected ||= run(cruby, code).first
      output, error = run([pico], code)
      different << [name, error.lines.grep_v(/^\s+(from |\[)|terminated with/).last.to_s.chomp] if output != expected
    end
  end
end.each(&:join)

puts "#{programs.size - different.size} of #{programs.size} the same"
different.size.times.map { different.pop }.sort.each { |name, error| puts "  #{name}: #{error}" }
