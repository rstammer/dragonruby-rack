require "rails/generators"

module DragonRuby
  module Generators
    # rails g dragonruby:mount underwater
    #
    # Writes the one line that is easy to get subtly wrong: the mount has to
    # point at a directory outside public/, and the game is linked with a
    # trailing slash.
    #
    # The namespace is declared rather than derived. Rails would camelize
    # "dragonruby" to Dragonruby and look for that constant; the gem's module is
    # DragonRuby, so the two are spelled out separately here.
    class MountGenerator < ::Rails::Generators::Base
      namespace "dragonruby:mount"

      argument :name, type: :string,
               desc: "Name of the game — becomes both the directory and the URL path"

      class_option :path, type: :string, default: nil,
                   desc: "Directory holding the bundle (default: <games_root>/<name>)"
      class_option :at, type: :string, default: nil,
                   desc: "URL path to mount at (default: /<name>)"

      def create_bundle_directory
        empty_directory bundle_path
        create_file File.join(bundle_path, ".keep"), "" unless File.exist?(File.join(destination_root, bundle_path, ".keep"))
      end

      def add_the_mount
        routes = File.join(destination_root, "config/routes.rb")
        unless File.exist?(routes)
          say_status :skip, "config/routes.rb not found — add this yourself:\n#{mount_line}", :yellow
          return
        end

        if File.read(routes).include?(%("#{url_path}"))
          say_status :identical, "#{url_path} is already mounted in config/routes.rb", :blue
          return
        end

        inject_into_file "config/routes.rb", comment + mount_line + "\n",
                         after: /Rails\.application\.routes\.draw do\n/
      end

      def tell_them_what_is_missing
        say_status :next, "put an HTML5 export into #{bundle_path}, e.g.:", :green
        say "         rake dragonruby:install[path/to/#{name}-html5.zip,#{name}]"
        say_status :link, "then the game is at #{url_path}/ (the trailing slash matters in links)", :green
      end

      private

      def bundle_path
        options[:path] || File.join(games_root, name)
      end

      def games_root
        ::Rails.application.config.dragonruby.games_root
      rescue StandardError
        "games"
      end

      def url_path
        options[:at] || "/#{name}"
      end

      def mount_line
        %(  mount DragonRuby::Rack::Game.new(Rails.root.join("#{bundle_path}")) => "#{url_path}"\n)
      end

      def comment
        <<~RUBY
            # #{name} — a DragonRuby HTML5 export, served cross-origin isolated so its
            # WASM runtime can use SharedArrayBuffer. The bundle lives outside public/
            # on purpose: Rails' static file server runs before the router and would
            # serve it without those headers. Link to it as #{url_path}/
        RUBY
      end
    end
  end
end
