# CRuby has it, and Ract asks a timeout for it. Of PicoRuby's numbers only Complex answers it, as of bfe79ff.
class Numeric
  def real? = true unless method_defined?(:real?)
end
