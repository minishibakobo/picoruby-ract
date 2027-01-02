# How picoruby-ract works

> **For** people who change this gem. If you only use it, the [README](../README.md) is enough

This page describes the code of the commit that it is in, with ract 1.1.0 and PicoRuby `bfe79ff`. It changes when any of them changes.

## The parts

```
Your program
  picoruby-ract              comes in with require 'ract'
    (the ract gem)             Ract itself, downloaded by the build, not a character changed
    mrblib/before/thread.rb    what stands in for Thread and Mutex inside a Ractor
    mrblib/board/process.rb    what stands in for Process, only on boards
    mrblib/board/scope.rb      what stands in for SystemExit and warn, only on boards
    mrblib/after/isolate.rb    does three things of Ract's Isolate in another way
    mrblib/after/context.rb    checks a timeout without Numeric#real?
  picoruby-ract-global       comes in with require 'ract/global' (gems/)
    (the ract gem)             its ract/global.rb
  picoruby-proc-self         ProcSelf.used_by? (gems/). A gem of its own that knows nothing of Ract
  picoruby-ract-clock        RactClock.now, only on boards (gems/)
picoruby-ractor              Ractor. It has nothing that is only there for Ract
```

Ract is written almost entirely with what the Ractors of CRuby 4.1 offer: `Ractor.new`, `Ractor::Port`, `Ractor.shareable_proc`, `Ractor.make_shareable` and so on. picoruby-ractor offers the same, so most of Ract runs as it is. This gem has only what lies outside of that.

## What we hold to

1. **We do not keep Ract here, and we do not change it.** `mrbgem.rake` reads the order of the files from `ract.rb`, and compiles them as they are between `mrblib/before/` (for a board, `mrblib/board/` too) and `mrblib/after/`. What has to be different on PicoRuby is written here from scratch, in a module that goes in front of Ract's.
2. **Programs that do not use Ract are not affected.** The gem has `lazy_init`, so nothing is initialized before `require 'ract'`. `require 'ract'` adds nothing to a class outside of Ract, and replaces nothing there: `test/outside_test.rb` compares all of them before and after. `require 'ract/global'` is the exception, because that is what Ract has it for.
3. **You write the same code as for Ract on CRuby.** The README lists the differences that are left.
4. **PicoRuby, mruby and picoruby-ractor stay as they are.** We patch nothing, put no header or function of our own in the place of theirs, and do not write into the settings of their gems. What we use is in their public headers, their documents and their Ruby methods. `test/untouched.rb` checks a build for it.
5. **Two `conf.gem` in the build config are all a user needs.** The gems it needs are dependencies in `mrbgem.rake`, and it downloads Ract by itself.

## The reasons for each part

**Why Ract comes with `gem fetch`.** The gem is for CRuby 4.1 or later, so `gem install` and Bundler refuse it on the older CRuby that runs the build. `gem fetch` gets just the file of the gem and does not look at that condition (checked with RubyGems 3.5). `ract_gem.rb` fixes the version and the SHA256, and stops if they do not match. The directory gets its name only after everything has been unpacked, so what an interrupted build leaves is never used. It is `build/repos/NAME_OF_THE_BUILD/`, where PicoRuby keeps the other gems that it downloads. `rake clean` leaves it there, and `rake deep_clean` deletes it.

The files and their order are read from `ract.rb`, so Ract has to be there when `mrbgem.rake` is read. It is downloaded only the first time.

**What is different about Isolate.** This is the part of Ract that gives a `go` block copies of its variables and of `self`. Three things in it work only on CRuby. `mrblib/after/isolate.rb` does those and leaves the rest to Ract with `super`.

- Ract looks at CRuby's compiled code (`RubyVM::InstructionSequence`) to see whether a block uses `self`. Here `ProcSelf.used_by?` answers that.
- For a short time, Ract replaces the contents of variables with the copies. Another Thread that reads them then would see a copy, so Ract raises the priority of its own Thread. On PicoRuby, the priority of the main Thread does not reach its `Task`, so we raise that of the `Task`. Putting the priority back does not give the other `Task`s a turn, so we call `Thread.pass` at the end.
- Ract reads the messages of errors with regular expressions, which do not work inside a Ractor. There we read them with the methods of String. What Ract says about a variable that changes is asked of Ract once, in the main Ractor, so that the words are the same in both places.

**Why Context has a check of its own.** Ract asks a timeout for `real?`, which of PicoRuby's numbers only Complex has. To give it to `Numeric` would change a class of the whole program. So `mrblib/after/context.rb` asks the same questions without that one, and leaves what is not a number, and what answers `real?`, to Ract.

**Why there are stand-ins for Thread and Mutex.** Ract uses `Thread.current[]` for `defer` and other things, and each `Ract::Task` has a lock. Inside a Ractor of picoruby-ractor there is neither. With `Ract::Thread` and `Ract::Mutex`, code inside `module Ract` finds these before the ones outside with the same names. In the main Ractor they hand out the real ones. They are `private_constant`, so programs do not see them.

**Why `ProcSelf.used_by?` is a gem of its own.** It needs C code that reads bytecode, and it is useful without Ract. It reads it with what `mruby/irep.h` and `mruby/opcode.h` offer, the `FETCH_` macros among them, so the size of an instruction is not written down here. When you move to an mruby with new or changed instructions, check the list of instructions that touch `self` (the `switch` in `uses_self`, in `uses_self.c`). It is not a method of `Proc`, because that class is mruby's.

**Why `ract/global` is a gem of its own.** The Ruby code of a gem in PicoRuby all comes in at once. The `include` into `Object` has to wait for `require 'ract/global'`, so it is separate.

**Why the build config names four gems.** Ract also uses `Binding`, finalizers and `ObjectSpace::WeakKeyMap` inside Ractors. picoruby-ractor puts only gems that were checked into Ractors, and takes others from the build config: `g.ractor gems:`. Our `mrbgem.rake` can not do it for the user: when it runs, picoruby-ractor has read its settings already. So it looks into `ractor_capabilities.json`, the list that picoruby-ractor writes, and stops the build where one is missing. For the four, we checked in the source that they have no `static` variables that change. Check again when you move to another PicoRuby. Once they are in `safe_gems` of picoruby-ractor, nobody has to name them, and the check passes as it is.

**Why boards have a Process inside Ract.** Ract calls `Process.pid` and `Process.clock_gettime`. mruby-process is for systems that have processes, and does not build for a board. So there `mrblib/board/process.rb` has just these two, inside `module Ract` like the stand-ins for Thread and Mutex, and the program still has no `Process`. The clock is that of picoruby-ractor, from its `ractor_hal.h`. It needs C, as the Ractors have no clock of `Machine`, and that of `Time` can be set.

**Why boards have a SystemExit and a `warn` inside Ract.** When a task ends with an error, Ract reports it, and asks for these two on the way. They come from mruby-exit and mruby-io, which a board does not have, and the caller would get a NameError in place of the error itself. `exit` does nothing on a board, so this SystemExit is never raised.

## After a change

Put picoruby-ractor and PicoRuby next to this repository, and run these inside it.

```sh
rake test                                  # builds what changed, and runs the tests
rake compat CRUBY=/path/to/ruby-4.1        # runs the same programs on CRuby and compares the output
rake asan                                  # after a change to C code
rake bench                                 # how long go and channels take, and the memory
```

With `RACT=/path/to/ract` (a working tree of Ract), `rake compat` also runs the examples in Ract's documents that show their output. These are the ones that differ, and why.

| Example | Reason |
|---|---|
| `README.md:16` | This build does not have `mruby-bigint`. With `build_config/default.rb` of PicoRuby it is the same |
| `chans.md:118` | There is no `timeout` library |
| `contexts.md:145` | Other Threads stop too while a pipe is read |
| `contexts.md:168` | `trap('TERM')` has no effect (in PicoRuby) |
| `errors.md:13` | The message of the exception from `Integer("ten")` differs |

## Moving to a newer version of Ract

1. Get it with `gem fetch ract --version NEW_VERSION`, and unpack it with `gem unpack`.
2. Compare it with the present version with `diff -r`. If `lib/ract/isolate.rb` changed, see whether the methods that `mrblib/after/isolate.rb` stands in front of (`call`, `swap` and `blocked_by`) and those that it calls (`capture` and `copy`) are still there and do the same. The same goes for `check_timeout` in `lib/ract/context.rb` and `mrblib/after/context.rb`.
3. Look for new uses of `Thread`, `Mutex`, `RubyVM` and regular expressions.

   ```sh
   grep -rnE 'Thread|Mutex|RubyVM|=~|match|\[/' ract-NEW_VERSION/lib
   ```

4. Change `VERSION` and `SHA256` in `ract_gem.rb`. Get the SHA256 with `sha256sum ract-NEW_VERSION.gem`, and check that the file of the same name in the releases of Ract on GitHub has the same one.
5. Run `rake test` and `rake compat`. Update the version numbers in the documents, and `sig/ract.rbs`.
