class UsesSelfTest < Picotest::Test
  def test_what_needs_self
    [
      proc { self }, proc { puts }, proc { puts 1 }, proc { puts(&nil) }, proc { @a }, proc { @a = 1 },
      proc { [1].each { @a } }, proc { |x = self| x }, -> { -> { self } }
    ].each { |block| assert_true block.uses_self? }
  end

  def test_what_does_not
    a = 1
    [
      proc {}, proc { 1 + a }, proc { [a].map { |x| x.to_s } }, proc { |x, y: 2| x.foo(y) }, proc { Time.now }, proc { $a },
      :foo.to_proc
    ].each { |block| assert_false block.uses_self? }
  end

  # so many strings and names that the instructions get wide operands, ahead of the one that counts
  def test_wide_operands
    strings = (1..300).map { |i| "x = 'x#{i}'" }.join("\n")
    assert_false eval("proc do\n#{strings}\nend").uses_self?
    assert_true eval("proc do\n#{strings}\n@a\nend").uses_self?
    calls = (1..300).map { |i| "a.m#{i}(1)" }.join("\n")
    assert_false eval("a = 1; proc do\n#{calls}\nend").uses_self?
    assert_true eval("a = 1; proc do\n#{calls}\nself\nend").uses_self?
  end
end
