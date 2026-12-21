require "bundler/setup"

# require "pry"
# require "pry-byebug"
require "rspec/its"

Warning[:deprecated] = true

require_relative "support/simplecov"

RSpec.configure do |config|
  config.filter_run_when_matching :focus
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.order = :defined
  config.expect_with(:rspec) { |c| c.syntax = :expect }
  config.raise_errors_for_deprecations!
end

Dir["#{__dir__}/support/**/*.rb"].each { |f| require f }

require "debug"
require_relative "../pass_password_word_generator"
