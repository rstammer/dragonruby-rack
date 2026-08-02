require "dragonruby/rack/bundle"

namespace :dragonruby do
  desc "Install a published HTML5 export: rake dragonruby:install[path/to/game-html5.zip,underwater]"
  task :install, [ :zip, :name ] => :environment do |_task, args|
    zip = args[:zip] or abort "usage: rake dragonruby:install[path/to/game-html5.zip,name]"
    name = args[:name] or abort "usage: rake dragonruby:install[path/to/game-html5.zip,name]"

    games_root = Rails.application.config.dragonruby.games_root
    into = Rails.root.join(games_root, name)

    path = DragonRuby::Rack::Bundle.install(zip, into, force: ENV["FORCE"] == "1")
    size = Dir.glob(File.join(path, "**", "*")).sum { |f| File.file?(f) ? File.size(f) : 0 }

    puts "Installed #{File.basename(zip)} into #{into} (#{(size / 1_048_576.0).round(1)} MB)"
    puts "Mount it with: mount DragonRuby::Rack::Game.new(Rails.root.join(\"#{games_root}/#{name}\")) => \"/#{name}\""
  rescue DragonRuby::Rack::Bundle::Error => e
    abort "dragonruby:install — #{e.message}"
  end
end
