class Array
  def each_combination
    case size
    when 0
      nil
    when 1
      first.each { yield [it] }
    else
      first, *rest = self

      first.each do |element|
        rest.each_combination do |combination|
          yield [element, *combination]
        end
      end
    end
  end
end
