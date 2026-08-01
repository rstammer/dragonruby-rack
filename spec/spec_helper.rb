require "dragonruby-rack"
require "rack/test"

module FixturePaths
  def bundle_path
    File.expand_path("fixtures/bundle", __dir__)
  end
end

RSpec.configure do |config|
  config.include Rack::Test::Methods
  config.include FixturePaths

  config.expect_with(:rspec) { |c| c.syntax = :expect }
  config.disable_monkey_patching!
  config.order = :random
end
