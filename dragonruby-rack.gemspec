require_relative "lib/dragonruby/rack/version"

Gem::Specification.new do |spec|
  spec.name = "dragonruby-rack"
  spec.version = DragonRuby::Rack::VERSION
  spec.authors = ["Robin Stammer"]
  spec.email = ["robin.stammer@posteo.de"]

  spec.summary = "Serve a DragonRuby GTK HTML5 export from a Rack or Rails app"
  spec.description = <<~TEXT.strip
    A mountable Rack endpoint that serves a DragonRuby GTK HTML5 export with the
    cross-origin isolation headers its WASM runtime needs, and rebases the
    bundle's relative asset links so it works under any mount path. Ships an
    optional Rails generator and rake task; the Rack app itself needs no Rails.
  TEXT
  spec.homepage = "https://github.com/rstammer/dragonruby-rack"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1"

  spec.metadata = {
    "homepage_uri" => spec.homepage,
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true",
  }

  spec.files = Dir[
    "lib/**/*.rb",
    "lib/**/*.rake",
    "README.md",
    "CHANGELOG.md",
    "LICENSE.txt",
  ]
  spec.require_paths = ["lib"]

  spec.add_dependency "rack", ">= 2.2"

  # Rails is deliberately not a runtime dependency: the railtie and the
  # generator load only when Rails is already there, so a Sinatra or plain-Rack
  # user does not pull a framework in behind this gem.
end
