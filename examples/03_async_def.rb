# Three waits at the same time: together they take as long as one
require 'ract'

class Weather
  include Ract::Async

  STATIONS = { 'harbor' => 14, 'airport' => 11, 'summit' => 3 }

  def coldest = Ract.all(STATIONS.keys.map { |name| ask(name) }).min_by(&:last)

  async def ask(name)
    sleep 0.2   # in place of a request
    [name, STATIONS[name]]
  end
end

started = Time.now
p Weather.new.coldest            # => ["summit", 3]
p((Time.now - started) < 0.5)    # => true: about 0.2 seconds, not 0.6
