require 'digest'
require 'fileutils'
require 'rubygems/package'
require 'tmpdir'

# Ract itself is not in this repository. A build gets the gem with `gem fetch`, which does not mind that the gem is for a
# newer CRuby than the one that builds, and keeps it beside the other gems that it has downloaded.
module RactGem
  VERSION = '1.1.0'
  SHA256 = '8f9214977fc2c2ae34253fbc39a5f4b40f3a6757edcd8184785dbaf97d7b899b'
  NAME = "ract-#{VERSION}"

  OTHERWISE = <<~TEXT
    To build with a Ract that you have already, name its directory, the one with lib/ract.rb in it: RACT=/path/to/#{NAME}
    Where the network works, `gem fetch ract --version #{VERSION}` and `gem unpack #{NAME}.gem` make one.
  TEXT

  # The lib/ of Ract: that of RACT, or that of the gem, kept in the directory
  def self.lib(directory)
    given = ENV['RACT'].to_s
    ract = given.empty? ? "#{directory}/#{NAME}" : File.expand_path(given)
    fetch(directory) if given.empty? && !File.directory?(ract)
    raise "picoruby-ract: RACT=#{given} has no lib/ract.rb" unless File.file?("#{ract}/lib/ract.rb")

    "#{ract}/lib"
  end

  # It gets its name when it is complete, so what an interrupted build leaves is not taken for it
  def self.fetch(directory)
    FileUtils.mkdir_p directory
    Dir.mktmpdir('ract', directory) do |dir|
      puts "picoruby-ract: getting #{NAME}"
      unless system('gem', 'fetch', 'ract', '--version', VERSION, '--platform', 'ruby', chdir: dir)
        raise "picoruby-ract: `gem fetch` could not get #{NAME}. What it said is above.\n#{OTHERWISE}"
      end
      gem = "#{dir}/#{NAME}.gem"
      sum = Digest::SHA256.file(gem).hexdigest
      if sum != SHA256
        raise "picoruby-ract: #{NAME}.gem is not the one that this version is for. Nothing of it is kept.\n" \
              "  expected SHA256 #{SHA256}\n  got             #{sum}\n" \
              "See which server `gem sources` names.\n#{OTHERWISE}"
      end
      Gem::Package.new(gem).extract_files("#{dir}/#{NAME}")
      File.rename("#{dir}/#{NAME}", "#{directory}/#{NAME}")
    end
  end
  private_class_method :fetch
end
