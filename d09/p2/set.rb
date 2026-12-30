class Set
  def pop = empty? ? nil : first.tap { delete(it) }
end
