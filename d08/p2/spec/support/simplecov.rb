require "simplecov"

SimpleCov.start do
  skip "spec/support"

  enable_coverage :branch, :method
  #   minimum_coverage line: 100, branch: 100
  minimum_coverage branch: 100, line: 100, method: 100
end
