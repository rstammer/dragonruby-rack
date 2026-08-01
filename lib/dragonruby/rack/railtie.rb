require "rails/railtie"

module DragonRuby
  module Rack
    # Everything Rails-specific in the gem is here and in lib/generators. The
    # railtie is loaded only when Rails is already in the process (see
    # lib/dragonruby/rack.rb), so requiring this file is what makes the gem a
    # Rails gem — nothing else in it knows about Rails at all.
    class Railtie < ::Rails::Railtie
      # config.dragonruby.games_root — where bundles live, relative to the app
      # root. Only the rake task and the generator read it; the Rack app itself
      # takes a plain path and has no configuration.
      config.dragonruby = ActiveSupport::OrderedOptions.new
      config.dragonruby.games_root = "games"

      rake_tasks do
        load File.expand_path("../../tasks/dragonruby.rake", __dir__)
      end
    end
  end
end
