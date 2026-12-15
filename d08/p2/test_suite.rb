def run_all_tests
  private_methods.grep(/\Atest_/).each do |method|
    # puts "running: #{method}"
    send(method)
  end
end

def assert_equal(expected, actual)
  if expected == actual
    green { print "." }
  else
    red { print "F" }

    red do
      STDERR.puts
      STDERR.puts
      warn "Expected #{expected} but got #{actual}"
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
  yield
  print "\e[0m"
end

puts
