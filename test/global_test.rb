require 'ract/global'

class GlobalTest < Picotest::Test
  class Plain
    def double(n) = go { n * 2 }.value
    async def later(n) = n + 1
  end

  def test_every_class_has_the_words
    assert_equal 4, Plain.new.double(2)
    assert_equal 3, Plain.new.later(2).value
  end

  def test_the_global_file_brings_ract
    assert_false require('ract')
    assert_equal 1, Ract.go { 1 }.value
  end
end
