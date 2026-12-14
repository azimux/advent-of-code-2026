def run_all_tests
  private_methods.grep(/\Atest_/).each do |method|
    # puts "running: #{method}"
    send(method)
  end
end

class LocationSpace
  def assert(*args)
    args.each_slice(3) do |label, x, y|
      expected_location = Vector[x, y]
      actual_location = self[label]

      if actual_location == expected_location
        green { print "." }
      else
        red do
          warn "Expected #{label} to be at #{expected_location} but was at #{actual_location.inspect}"
        end

        exit 1
      end
    end

    self
  end

  def assert_alias(from, to)
    self[from]

    if label_to_aliases[from]&.include?(to)
      green { print "." }
    else
      red do
        warn "Expected #{from} to be an alias of #{to}"
      end

      exit 1
    end

    self
  end

  def green
    print "\e[0;32m"
    yield
    print "\e[0m"
  end

  def red
    print "\e[0;35m"
    STDERR.puts
    STDERR.puts
    STDERR.puts
    warn "For these instructions: "
    STDERR.puts
    warn original_instructions
    STDERR.puts
    yield
    STDERR.puts
    print "\e[0m"
  end
end

puts
