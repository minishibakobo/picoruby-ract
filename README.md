# picoruby-ract

> **For** people who want to use `go` and channels in a PicoRuby program. To change this gem, see [how it works](docs/design.md).

This library (an mrbgem) lets you write `go { }` in PicoRuby, as in Go, and do several jobs at the same time on several cores. It runs [Ract](https://github.com/thadeu/ract), a gem for CRuby by Thadeu Esteves Jr, on PicoRuby as it is.

```ruby
require 'ract'

class AccessLog
  include Ract::Async

  def initialize(folder, days)
    @folder = folder
    @days = days
  end

  # Reads the log of every day at the same time, and answers { day => its busiest hour }
  def busiest_hours = Ract.all(@days.map { |day| go { [day, busiest(day)] } }).to_h

  private

  # Lines such as "09:41 /cart"
  def busiest(day)
    hours = File.foreach("#{@folder}/#{day}.log").map { |line| line.split(':').first.to_i }
    hours.tally.max_by { |_hour, requests| requests }.first
  end
end

p AccessLog.new("logs", %w[mon tue wed]).busiest_hours
```

In Ruby, a `Ractor` is what spreads computation over several cores. The block of a `Ractor` cannot see anything outside, so you have to pass every value it uses as an argument. With `go`, you can use the variable `day`, the instance variable `@folder` and your own method `busiest` as they are, because Ract copies what the block reads and passes it along.

There are two things to learn first.

- **`go { }` is for computing**, such as summing up, converting and parsing. It runs in a Ractor, and several of them run at the same time on several cores.
- **`async def` is for waiting**, such as for an HTTP response or a timer. The method runs in a Thread. It does not compute any faster, but the waits overlap.

Both start at once and return a `Ract::Task`, whose `value` waits for the result. An exception raised inside is raised again where you call `value`, with its original class.

The program above behaves the same on CRuby 4.1 with the ract gem installed.

**This is a prototype.** There are no versioned releases, and the way you use it may change. What this page says was checked with ract 1.1.0 and PicoRuby `bfe79ff` on Linux (x86_64). What we checked elsewhere is under [Where it runs](#where-it-runs).

## What it is good for

- **Summing up many files at once, such as a CSV file for each shop or a log for each day.** It fits when you have many jobs and each of them has much to compute, because starting a `go` takes time too.
- **Using results as they come.** For example, you convert many images and save each one as soon as it is done.
- **Timeouts and cancellation.** With `select` and `context` you can write things like "answer with whatever has arrived in 5 seconds".

In these cases, something else fits better.

| Situation | What fits |
|---|---|
| Thousands of small jobs | Put many of them into one bundle, and pass the bundles to `go`. Or use `Ractor` directly |
| One worker that keeps running and receives messages all the time (a WebSocket connection, for example) | Use `Ractor` directly. A channel is slower, because each message passes through one more worker in between |
| Only waiting for an API or a database | `async def`, or the `Task` that PicoRuby already has |

## Where it runs

| Platform | What we checked |
|---|---|
| Linux (x86_64) | All tests pass |
| macOS (Apple silicon) | All tests passed on 27.3, also under AddressSanitizer and UndefinedBehaviorSanitizer, and the programs that we compare with CRuby 4.1.0 printed the same. That was `5cbf2dd`, an older version of this gem |
| Boards, such as the RP2350 | The gem has [what a board needs](docs/design.md#the-reasons-for-each-part) in place of processes and signals. Whether programs run on a real board is not confirmed |
| wasm | Not tried |
| The PicoRuby that runs on mruby/c (FemtoRuby) | **Not supported**, because [picoruby-ractor](https://github.com/minishibakobo/picoruby-ractor), which this gem is built on, does not support it. This is future work |

## Try it

You need Git, CRuby (we used 3.3 on Linux and 4.1 on macOS) and a C compiler to build (on Ubuntu, `git ruby rake gcc make`; on macOS, the Xcode command line tools). Put this repository, picoruby-ractor and PicoRuby side by side, and build. Ract is downloaded during the build.

```sh
git clone https://github.com/minishibakobo/picoruby-ract
git clone https://github.com/minishibakobo/picoruby-ractor
git clone https://github.com/picoruby/picoruby
cd picoruby
git checkout bfe79ff14051f0820415361abd3821a69392cfed   # the version we checked
git submodule update --init --recursive --depth 1
MRUBY_CONFIG="$PWD/../picoruby-ract/build_config/host.rb" rake all
build/ract/bin/picoruby ../picoruby-ract/examples/01_go.rb
```

If it prints `[12, 13, 14, 15, 16, 17, 18]`, it works. There are more examples in [examples/](examples).

## Add it to your own build

PicoRuby is built with the gems that are listed in a Ruby file, the build config. Add these two where the `conf.gem` and `conf.gembox` lines are. This gem downloads Ract, and adds the other gems it needs, by itself. The four names tell picoruby-ractor which more gems its Ractors have: Ract uses them there. Without them the build stops and says so.

```ruby
conf.gem(gemdir: "/path/to/picoruby-ractor/gems/picoruby-ractor") do |g|
  g.ractor gems: %w[mruby-binding mruby-proc-binding mruby-objectspace-finalizer mruby-objectspace-weakmap]
end
conf.gem gemdir: "/path/to/picoruby-ract"
```

Start your program with `require 'ract'`. Without it, nothing happens even if the gem is built in. With `require 'ract/global'`, you can use `go` and `async def` in every class, without `include Ract::Async`.

Ract itself is not in this repository. In the first build, the `gem` command that comes with CRuby gets version 1.1.0 from RubyGems, and the build keeps it in `build/repos/` of PicoRuby. Later builds use what is there and do not download it again.

If the machine that builds cannot reach RubyGems, get the gem on one that can, copy it over, and name its directory with `RACT`.

```sh
gem fetch ract --version 1.1.0 && gem unpack ract-1.1.0.gem   # makes ract-1.1.0/
RACT=/path/to/ract-1.1.0 MRUBY_CONFIG=... rake all
```

## What else you can write

| You want to | Code |
|---|---|
| Start one job and get its result later | `task = Ract.go { … }`, `task.value` |
| Wait for all, and get the results in order | `Ract.all(tasks)`, `Ract.all(tasks, timeout: 5)` |
| Pass values between jobs | `ch = Ract.make(:chan, 10)`, `ch << 1`, `ch.take`, `ch.each { … }`, `ch.close` |
| Wait for the end without the results | `wg = Ract.make(:wait_group)`, `wg.go { … }`, `wg.wait` |
| Take whatever comes first | `case Ract.select(a, b, after: 5)`, `in [^a, value]`, `in :timeout` |
| Tell jobs to stop, at a time or at once | `Ract.context(timeout: 5) { \|ctx\| … }`, `ctx.check`, `ctx.sleep(1)` |
| Clean up at the end | `defer { … }` inside `go` or `async def` |

You write all of this in the same way as with Ract on CRuby. For details, read the [documentation of Ract](https://github.com/thadeu/ract/blob/main/docs/README.md). Its chapters on Rails and Sidekiq do not apply to PicoRuby. The types of the methods are in [sig/ract.rbs](sig/ract.rbs).

## The rules inside go

These are the same as for Ract on CRuby.

- What arrives is a frozen copy. Adding to an array from outside raises `FrozenError`. Return a new value instead.
- You cannot use a variable whose value changes later (`Ract::IsolationError`). Put the value into another variable first, as in `value = n`.
- You cannot pass an open file or a socket. Pass the path, and open the file inside.
- You cannot read a constant that holds something that can be changed, such as `LIST = ["a"]`. Written as `LIST = Ractor.make_shareable(["a"])`, it can be read.
- If you use an `@variable` or a method, the whole object is copied. In a class that holds something large, put only the values you need into variables first.

## Differences from CRuby

**Some things cannot be used inside `go`.** In the main program, all of them work as usual. The conditions come from picoruby-ractor and PicoRuby, and the examples are from this version. This is not a full list.

| Condition | Examples | Use instead |
|---|---|---|
| It creates a Thread | Methods with `async def`, `ctx.on_cancel`, `Thread.new` (`Ractor::Error`) | Another `go` inside the `go` |
| It uses a gem that picoruby-ractor does not put into Ractors | `Regexp` and regular expression literals, `Mutex`, `Dir` (`Ractor::Error`) | `split(',')` or `index`. List a `Dir` in the main program and pass the list |
| It reads something that only the main program has | `ENV` (`Ractor::IsolationError`) | Put the value into a variable first |

We also found these differences.

- **Starting a `go` in the main program is slow.** Started inside a `go`, it is much faster. To start dozens of them, start them inside one `go`. `rake bench` shows both on your machine.
- In an `async def`, reading the output of a command (`` `cmd` ``, `IO.popen`) or a pipe does not overlap with other waits. Other Threads stop too while it reads. HTTP, `system` and `sleep` do overlap.
- Some signals cannot be handled with `trap`. For example, `TERM` ends the program even with `trap('TERM')`. `INT` (Ctrl+C) can be handled.
- If the program ends while an `async def` is still running, the message of an exception, `thread killed`, goes to the standard error output. The program ends in the same way.
- Even with `Thread.report_on_exception = false`, exceptions inside a `go` are printed to the standard error output.
- PicoRuby has no `require 'timeout'`. Use a `timeout:` argument or a `context`.
- The messages of exceptions from built-in methods may differ (`Integer("ten")`, for example).

## Development

How this gem works, and how to move to a newer version of Ract, is in [docs/design.md](docs/design.md).

## License

This repository is under the [MIT License](LICENSE).

A build also contains [Ract](https://github.com/thadeu/ract), which is not in this repository. Its author is Thadeu Esteves Jr, and it is under the MIT License too. The gem that the build downloads includes its license.
