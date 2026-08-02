require "rack"

module DragonRuby
  module Rack
    # Serves a DragonRuby GTK HTML5 export as a self-contained, cross-origin
    # isolated static bundle, mountable at any path in a Rack or Rails app:
    #
    #   mount DragonRuby::Rack::Game.new("games/underwater") => "/underwater"
    #
    # Why this exists: DragonRuby's WASM runtime uses SharedArrayBuffer, which
    # the browser only hands out to a *cross-origin isolated* document — one
    # served with both COOP and COEP. Rails' public/ file server
    # (ActionDispatch::Static) runs before the router and cannot set these
    # headers per path, which is why the bundle belongs outside public/ and is
    # served exclusively through this endpoint.
    #
    # Everything in here refers to the real Rack as ::Rack. Inside
    # DragonRuby::Rack, a bare `Rack::Static` resolves to
    # DragonRuby::Rack::Static and raises NameError — the one price of naming
    # the module after the gem.
    class Game
      # The two headers that put the document into cross-origin isolation.
      # Without them the WASM runtime cannot allocate its SharedArrayBuffer and
      # refuses to boot. Same-origin subresources (all of the bundle) satisfy
      # require-corp without a per-file Cross-Origin-Resource-Policy header.
      ISOLATION_HEADERS = {
        "cross-origin-opener-policy" => "same-origin",
        "cross-origin-embedder-policy" => "require-corp"
      }.freeze

      NOT_FOUND = ->(_env) { [ 404, { "content-type" => "text/plain" }, [ "Not found" ] ] }

      attr_reader :root

      # A missing directory is deliberately not an error. Routes are drawn at
      # boot, and a fresh clone has no build in it yet; raising here would stop
      # the whole app from starting over a game that has not been exported.
      # Requests simply 404 until the bundle is there.
      def initialize(root, index: "index.html")
        @root = root.to_s
        @static = ::Rack::Static.new(
          NOT_FOUND,
          root: @root,
          urls: [ "" ],   # serve every path under this mount from the bundle
          index: index, # directory requests ("/") resolve to index.html
        )
      end

      def call(env)
        env = normalize_root(env)
        status, headers, body = @static.call(env)
        ISOLATION_HEADERS.each { |key, value| headers[key] = value }
        body = rebase_html(body, headers, env) if html?(headers)
        [ status, headers, body ]
      end

      private

      # A request for the mount point itself arrives with an empty PATH_INFO
      # under Rack::URLMap, and Rack::Static only resolves its index for a path
      # ending in "/". So a plain Rack mount answered the bare URL with 404
      # while the same mount under Rails worked, because Rails normalizes the
      # path to "/" before the endpoint sees it. Same request, same app, two
      # answers — worth removing rather than documenting.
      def normalize_root(env)
        return env unless env["PATH_INFO"].to_s.empty?

        env.merge("PATH_INFO" => "/")
      end

      def html?(headers)
        headers["content-type"].to_s.include?("text/html")
      end

      # The bundle's index.html links its assets relatively (game.css, the
      # loader, gamedata/). Mounted under a subpath, those only resolve if the
      # document URL ends in a slash — which cannot be forced, since Rails
      # normalizes the path away before the mount sees it, and a redirect onto
      # the slash would be a loop. Injecting a <base> pointing at the mount root
      # makes every relative URL resolve either way.
      def rebase_html(body, headers, env)
        html = +""
        body.each { |chunk| html << chunk }
        body.close if body.respond_to?(:close)
        return [ html ] if html.empty? # HEAD carries no body — leave headers as-is

        base = "#{env['SCRIPT_NAME']}/"
        html = html.sub(/<head>/i, %(<head><base href="#{base}">))
        headers["content-length"] = html.bytesize.to_s
        [ html ]
      end
    end
  end
end
