class LocationSpace
  def assert(*args)
    args.each_slice(3) do |label, x, y|
      expected_location = Vector[x, y]
      actual_location = self[label]

      if actual_location == expected_location
        print "\e[0;32m"
        print "."
        print "\e[0m"
      else
        print "\e[0;35m"
        STDERR.puts
        STDERR.puts
        STDERR.puts
        warn "For these instructions: "
        STDERR.puts
        warn original_instructions
        STDERR.puts
        warn "Expected #{label} to be at #{expected_location} but was at #{actual_location.inspect}"
        STDERR.puts
        print "\e[0m"

        exit 1
      end
    end

    self
  end
end

puts
