# `require 'ract'` leaves every class and module that is not Ract's as it was: nothing is added, and nothing replaced.
class OutsideTest < Picotest::Test
  # Every module that a constant leads to, by its name
  def modules(from = Object, found = { 'Object' => Object })
    from.constants.each do |name|
      value = from.const_get(name)
      next if !value.is_a?(Module) || name == :Ract || found.value?(value)

      found["#{from}::#{name}"] = value
      modules(value, found)
    end
    found
  end

  def methods_of(mod)
    names = mod.instance_methods(false) + mod.private_instance_methods(false)
    names.to_h { |name| [name, mod.instance_method(name)] }
  end

  def test_require_ract
    # what comes in with ract, because Ract needs it, is PicoRuby's own
    %w[regexp time proc-self].each { |name| require name }
    before = modules.to_h { |name, mod| [name, [mod, mod.ancestors, methods_of(mod), methods_of(mod.singleton_class)]] }
    assert_true before.size > 50
    assert_true require('ract')
    different = before.flat_map do |name, (mod, ancestors, *methods)|
      now = [methods_of(mod), methods_of(mod.singleton_class)]
      changed = methods.zip(now).flat_map { |was, is| (was.keys | is.keys).reject { |m| was[m] == is[m] } }
      changed << :ancestors if mod.ancestors != ancestors
      changed.map { |m| "#{name} #{m}" }
    end
    assert_equal [], different
  end
end
