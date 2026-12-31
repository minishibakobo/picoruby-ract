require 'ract'

# What this gem does itself: the copies for a `go`, and what stands in for the Thread and the Mutex of a Ractor. That Ract
# behaves as on CRuby is for compat/.
class RactTest < Picotest::Test
  class Report
    include Ract::Async

    attr_reader :rate

    def initialize(rate, log = nil)
      @rate = rate
      @log = log
    end

    def totals(months) = Ract.all(months.map { |month| go { total(month) } })
    def total(month) = month * @rate
    def rates = go { [1, 2].map { |n| n * @rate } }.value
    def nothing_of_self(n) = go { n + 1 }.value

    async def later(n) = n * @rate
  end

  def error_of
    yield
    nil
  rescue => e
    [e.class, e.message]
  end

  def test_a_block_reads_variables_and_self
    a = 1
    b = [2]
    c = { d: 'x' }
    assert_equal [1, [2], { d: 'x' }], Ract.go { [a, b, c] }.value
    assert_equal [30, 60], Report.new(10).totals([3, 6])
    assert_equal [10, 20], Report.new(10).rates
  end

  def test_the_variables_stay_as_they_were
    list = [[1], 'a']
    Ract.go { list.size }.value
    assert_false list.frozen?
    assert_false list[0].frozen?
    list << 2
    assert_equal [[1], 'a', 2], list
  end

  # $stdin can not be copied, and only a block that uses self needs a copy of it
  def test_self_goes_along_only_if_the_block_uses_it
    report = Report.new(10, $stdin)
    assert_equal 2, report.nothing_of_self(1)
    error = error_of { report.rates }
    assert_equal Ract::IsolationError, error[0]
    assert_true error[1].start_with?('go: cannot copy self (RactTest::Report) into the block: ')
  end

  def test_the_error_names_the_variable
    n = 1
    n += 1
    assert_equal [Ract::IsolationError, 'go: `n` changes after it is set. Copy it first: value = n'], error_of { Ract.go { n } }
    files = [$stdin]
    error = error_of { Ract.go { files } }
    assert_equal Ract::IsolationError, error[0]
    assert_true error[1].start_with?('go: cannot copy `files` into the block: ')
    assert_equal [ArgumentError, 'go: pass a block, as in go { work(10) }'], error_of { Ract.go }
  end

  def test_everything_but_threads_inside_a_go
    inner = Ract.go do
      list = [1, 2, 3]
      sum = Ract.go { list.sum }
      chan = Ract.make(:chan, 1)
      Ract.go { chan << 4 }
      expired = Ract.context(timeout: 0.01) { |context| context.sleep(5) } rescue $!.class
      [sum.value, sum.value, chan.take, expired]
    end
    assert_equal [6, 6, 4, Ract::DeadlineExceeded], inner.value
  end

  # Inside a `go` there is no Regexp to read an error with
  def test_the_same_errors_inside_a_go
    outside = error_of { n = 1; n += 1; Ract.go { n } }
    inside = Ract.go do
      n = 1
      n += 1
      Ract.go { n }
    rescue Ract::IsolationError => e
      [e.class, e.message]
    end
    assert_equal outside, inside.value
    inside = Ract.go do
      files = [proc { 1 }]
      Ract.go { files }
    rescue Ract::IsolationError => e
      e.message
    end
    assert_true inside.value.start_with?('go: cannot copy `files` into the block: ')
  end

  def test_no_thread_inside_a_go
    error = error_of { Ract.go { Report.new(2).later(1) }.value }
    assert_equal Ractor::Error, error[0]
  end

  def test_an_async_def_and_a_go_in_a_thread
    assert_equal 20, Report.new(10).later(2).value
    list = [1, 2]
    assert_equal 3, Thread.new { Ract.go { list.sum }.value }.value
  end

  # While a variable holds the copy no other thread runs; right after they do again
  def test_other_threads
    turns = 0
    frozen = 0
    done = false
    list = [1]
    other = Thread.new do
      until done
        turns += 1
        frozen += 1 if list.frozen?
      end
    end
    20.times { Ract.go { list.size } }
    before = turns
    limit = Time.now.to_f + 5
    nil while turns == before && Time.now.to_f < limit
    done = true
    other.join
    assert_true turns > before
    assert_equal 0, frozen
  end

  # Ract's files see them; those who use Ract go on with their own
  def test_the_stand_ins_stay_inside
    assert_equal NameError, error_of { Ract::Thread }[0]
    assert_equal NameError, error_of { Ract::Mutex }[0]
    assert_false Report.const_defined?(:AsyncDef)
  end
end
