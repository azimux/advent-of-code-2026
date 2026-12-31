class Vector
  class << self
    def [](x, y) = new(x, y)
  end

  attr_accessor :x, :y

  def initialize(x, y)
    self.x = x
    self.y = y
  end

  def to_xy = to_a
  def to_vector = self

  def deconstruct = [x, y]
  def deconstruct_keys(...) = { x:, y: }
  def to_a = deconstruct
  def to_ary = deconstruct

  def ==(other) = x == other.x && y == other.y
  def eql?(other) = self.class == other.class && self == other
  def hash = [x, y].hash
end
