class NonImmediateWrapper < BasicObject
  attr_accessor :immediate_value

  def initialize(value) = update(value)
  def update(new_value) = self.immediate_value = new_value
  def method_missing(...) = immediate_value.send(...)
  def respond_to_missing?(...) = immediate_value.respond_to?(...)
end
