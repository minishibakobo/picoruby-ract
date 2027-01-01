class UsesSelfTest < Picotest::Test
  def test_what_needs_self
    [
      proc { self }, proc { puts }, proc { puts 1 }, proc { puts(&nil) }, proc { @a }, proc { @a = 1 },
      proc { [1].each { @a } }, proc { |x = self| x }, -> { -> { self } }
    ].each { |block| assert_true ProcSelf.used_by?(block) }
  end

  def test_what_does_not
    a = 1
    [
      proc {}, proc { 1 + a }, proc { [a].map { |x| x.to_s } }, proc { |x, y: 2| x.foo(y) }, proc { Time.now }, proc { $a },
      :foo.to_proc
    ].each { |block| assert_false ProcSelf.used_by?(block) }
  end

  def test_only_a_proc
    assert_raise(TypeError) { ProcSelf.used_by?(1) }
    assert_raise(TypeError) { ProcSelf.used_by?(nil) }
  end

  # so many strings and names that the instructions get wide operands, ahead of the one that counts
  def test_wide_operands
    strings = (1..300).map { |i| "x = 'x#{i}'" }.join("\n")
    assert_false ProcSelf.used_by?(eval("proc do\n#{strings}\nend"))
    assert_true ProcSelf.used_by?(eval("proc do\n#{strings}\n@a\nend"))
    calls = (1..300).map { |i| "a.m#{i}(1)" }.join("\n")
    assert_false ProcSelf.used_by?(eval("a = 1; proc do\n#{calls}\nend"))
    assert_true ProcSelf.used_by?(eval("a = 1; proc do\n#{calls}\nself\nend"))
  end
end
