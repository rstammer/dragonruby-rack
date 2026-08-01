RSpec.describe DragonRuby::Rack::Game do
  let(:app) { described_class.new(bundle_path) }

  # Mounted at a subpath, which is the only way this is ever used. Everything
  # below therefore carries SCRIPT_NAME, because half the things that can go
  # wrong here only go wrong under a mount.
  def mounted(path, env = {})
    get path, {}, { "SCRIPT_NAME" => "/underwater" }.merge(env)
  end

  describe "cross-origin isolation" do
    # Without both of these the WASM runtime cannot allocate its
    # SharedArrayBuffer and the game does not boot at all. They are the reason
    # the bundle is not simply dropped into public/.
    it "puts the document into cross-origin isolation" do
      mounted "/"

      expect(last_response.status).to eq(200)
      expect(last_response.headers["cross-origin-opener-policy"]).to eq("same-origin")
      expect(last_response.headers["cross-origin-embedder-policy"]).to eq("require-corp")
    end

    # require-corp applies to every subresource the document pulls in, so the
    # headers have to be on the .wasm and the .css too — not just on the page.
    it "carries them on subresources as well" do
      mounted "/gamedata/dragonruby-wasm.wasm"

      expect(last_response.status).to eq(200)
      expect(last_response.headers["cross-origin-opener-policy"]).to eq("same-origin")
      expect(last_response.headers["cross-origin-embedder-policy"]).to eq("require-corp")
    end

    it "carries them on a 404 too" do
      mounted "/nope.txt"

      expect(last_response.status).to eq(404)
      expect(last_response.headers["cross-origin-embedder-policy"]).to eq("require-corp")
    end
  end

  describe "the <base> rewrite" do
    # The bundle links game.css, the loader and gamedata/ relatively. Under a
    # mount those only resolve if the document URL ends in a slash, which
    # nothing can guarantee — so the document says where its root is instead.
    it "points relative assets at the mount root" do
      mounted "/"

      expect(last_response.body).to include(%(<base href="/underwater/">))
    end

    # The injection makes the body longer. A content-length left at the file
    # size truncates the page in the browser, and the missing bytes are the end
    # of the document — which is where the loader script sits.
    it "corrects content-length for the longer body" do
      mounted "/"

      expect(last_response.headers["content-length"].to_i).to eq(last_response.body.bytesize)
    end

    it "leaves non-HTML alone" do
      mounted "/game.css"

      expect(last_response.body).not_to include("<base")
      expect(last_response.headers["content-length"].to_i).to eq(last_response.body.bytesize)
    end

    # A HEAD response has the headers but no body to rewrite. Reading it as if
    # it had one used to be the way to blow up on an empty string.
    it "survives a HEAD request" do
      head "/", {}, "SCRIPT_NAME" => "/underwater"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to be_empty
    end
  end

  describe "the mount point itself" do
    it "serves the index for the bare mount path" do
      # What Rack::URLMap hands a mounted app for "/underwater" with no
      # trailing slash: an empty PATH_INFO. Rack::Static resolves its index
      # only for a path ending in "/", so this used to 404 in plain Rack while
      # working under Rails, which normalizes the path first.
      status, _headers, _body = app.call(
        ::Rack::MockRequest.env_for("http://example.org/underwater",
                                    "SCRIPT_NAME" => "/underwater", "PATH_INFO" => ""),
      )

      expect(status).to eq(200)
    end

    it "serves the index for the mount path with a slash" do
      mounted "/"

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("<canvas")
    end

    it "works through a real Rack::URLMap, both ways" do
      game = app
      mapped = ::Rack::Builder.new do
        map("/underwater") { run game }
      end.to_app

      %w[/underwater /underwater/].each do |path|
        status, = mapped.call(::Rack::MockRequest.env_for("http://example.org#{path}"))
        expect(status).to eq(200), "expected 200 for #{path}, got #{status}"
      end
    end
  end

  describe "serving the bundle" do
    it "serves the wasm as application/wasm" do
      mounted "/gamedata/dragonruby-wasm.wasm"

      expect(last_response.headers["content-type"]).to eq("application/wasm")
    end

    it "404s on anything not in the bundle" do
      mounted "/does-not-exist.js"

      expect(last_response.status).to eq(404)
    end

    # The mount serves a whole directory tree with urls: [""], so "everything
    # under here" had better mean exactly that and not one level up.
    it "does not climb out of the bundle" do
      status, _headers, body = app.call(
        ::Rack::MockRequest.env_for("http://example.org/underwater/x",
                                    "SCRIPT_NAME" => "/underwater",
                                    "PATH_INFO" => "/../outside.txt"),
      )
      served = +""
      body.each { |chunk| served << chunk }

      expect(served).not_to include("secret")
      expect(status).to eq(404)
    end
  end

  describe "a bundle that is not there yet" do
    # Routes are drawn at boot and a fresh clone has no export in it. Raising
    # here would stop the app from starting over a game nobody has built.
    it "does not stop the app from booting" do
      expect { described_class.new("/tmp/definitely-not-a-bundle-#{Process.pid}") }.not_to raise_error
    end

    it "404s until the bundle exists" do
      missing = described_class.new("/tmp/definitely-not-a-bundle-#{Process.pid}")
      status, = missing.call(::Rack::MockRequest.env_for("http://example.org/", "SCRIPT_NAME" => ""))

      expect(status).to eq(404)
    end
  end
end
