require 'ract'

# PicoRuby's numbers do not answer real?, which Ract asks the seconds of a context for (mrblib/after/context.rb)
class TimeoutTest < Picotest::Test
  def error_of
    yield
    nil
  rescue => e
    [e.class, e.message]
  end

  def wrong(shown) = [ArgumentError, "context: the timeout must be a number of seconds, got #{shown}"]

  def test_numbers_of_every_kind
    [0.01, 1e-2, 0].each { |seconds| assert_equal Ract::DeadlineExceeded, error_of { Ract.context(timeout: seconds).sleep(5) }[0] }
    assert_true Ract.context(timeout: 100).remaining > 90
  end

  def test_never
    assert_nil Ract.context(timeout: Float::INFINITY).remaining
  end

  def test_what_is_not_a_number_of_seconds
    assert_equal wrong('NaN'), error_of { Ract.context(timeout: Float::NAN) }
    assert_equal wrong('"1"'), error_of { Ract.context(timeout: '1') }
  end

  def test_inside_a_go
    assert_equal wrong('NaN'), Ract.go { Ract.context(timeout: 0.0 / 0.0) rescue [$!.class, $!.message] }.value
    assert_nil Ract.go { Ract.context(timeout: Float::INFINITY).remaining }.value
  end
end
