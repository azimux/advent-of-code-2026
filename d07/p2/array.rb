class Array
  def pairs
    0.upto(size - 2) do |i|
      (i + 1).upto(size - 1) do |j|
        yield self[i], self[j]
      end
    end
  end
end
