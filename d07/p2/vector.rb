class Vector
  class << self
    alias [] new
  end

  attr_accessor :x, :y

  def initialize(x, y)
    self.x = x
    self.y = y
  end

  def -@
    Vector[-x, -y]
  end

  def +(other)
    Vector[x + other.x, y + other.y]
  end

  def -(other)
    self + -other
  end

  def /(other)
    Vector[x / other, y / other]
  end

  def *(other)
    Vector[x * other, y * other]
  end

  def zero? = x.zero? && y.zero?
  def to_s = "#{x},#{y}"
  def inspect = to_s
  def ==(other) = other.is_a?(Vector) && x == other.x && y == other.y
end

Coordinates = Vector
