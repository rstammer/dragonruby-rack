# Changelog

## 0.1.0 — unreleased

Extracted from https://stammer.dev website, where it had been serving
[Underwater](https://github.com/rstammer/underwater) inside of a classical Rails app.

- `DragonRuby::Rack::Game` — mountable endpoint: cross-origin isolation headers
  on the document and every subresource, `<base>` injection so relative assets
  resolve under any mount path, `content-length` corrected for the longer body.
- A bare mount path (empty `PATH_INFO`, which is what `Rack::URLMap` hands a
  mounted app) now serves the index. It used to 404 in plain Rack while working
  under Rails, which normalizes the path first.
- `DragonRuby::Rack::Bundle.install` and `rake dragonruby:install` — replace the
  bundle directory from a published zip, refusing any destination that is not
  empty and holds no `index.html`, and verifying the result has an `index.html`
  and a `.wasm`.
- `rails g dragonruby:mount` — writes the mount into `config/routes.rb`.
- Railtie loads only when Rails is present; Rails is not a dependency.
