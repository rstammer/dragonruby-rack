require_relative "lib/dragonruby/rack/version"

Gem::Specification.new do |spec|
  spec.name = "dragonruby-rack"
  spec.version = DragonRuby::Rack::VERSION
  spec.authors = [ "Robin Stammer" ]
  spec.email = [ "robin.stammer@posteo.de" ]

  spec.summary = "Serve a DragonRuby GTK HTML5 export from a Rack or Rails app"
  spec.description = <<~TEXT.strip
    A mountable Rack endpoint that serves a DragonRuby GTK HTML5 export with the
    cross-origin isolation headers its WASM runtime needs, and rebases the
    bundle's relative asset links so it works under any mount path. Ships an
    optional Rails generator and rake task; the Rack app itself needs no Rails.
  TEXT
  spec.homepage = "https://github.com/rstammer/dragonruby-rack"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2"

  spec.metadata = {
    "homepage_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true"
  }

  spec.files = Dir[
    "lib/**/*.rb",
    "lib/**/*.rake",
    "README.md",
    "CHANGELOG.md",
    "LICENSE.txt",
  ]
  spec.require_paths = [ "lib" ]

  # Rack 3 only, and the reason is the header hash. Rack 3 requires response
  # header keys to be lowercase; Rack 2 left the case to whoever wrote them, and
  # its Rack::Files hands back "Content-Type". This endpoint has to *read* that
  # header to decide whether to rebase the HTML, so under Rack 2 the rebase
  # silently did not happen and a mounted game loaded no assets at all. 0.1.0
  # claimed to support both and did not. Supporting both again would mean
  # case-insensitive lookups forever; requiring Rack 3 makes the case a
  # guarantee instead of a thing to defend against.
  #
  # The floor is 3.0.3 and not 3.0, because Rack::URLMap up to 3.0.2 calls
  # Regexp.new with the third argument Ruby 3.2 removed. URLMap is what backs
  # both Rack::Builder#map and Rails' mount, so on the Ruby this gem requires,
  # anything below 3.0.3 raises ArgumentError the moment you mount it — which
  # is the only way this gem is ever used. CI runs the suite against exactly
  # this version so the bound stays a tested claim.
  #
  # The upper bound is there because Rack::Static's index resolution and the
  # header contract are what this gem sits on, and a major version is free to
  # change both.
  spec.add_dependency "rack", ">= 3.0.3", "< 4"

  # Rails is deliberately not a runtime dependency: the railtie and the
  # generator load only when Rails is already there, so a Sinatra or plain-Rack
  # user does not pull a framework in behind this gem.
end
