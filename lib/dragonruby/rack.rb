require_relative "rack/version"
require_relative "rack/game"
require_relative "rack/bundle"

# The Rails half is optional on purpose: the gem is a Rack gem, and a Sinatra or
# plain-Rack user should not pull a framework in behind it. Loading the railtie
# only when Rails is already present keeps that promise.
require_relative "rack/railtie" if defined?(::Rails::Railtie)

module DragonRuby
  module Rack
  end
end
