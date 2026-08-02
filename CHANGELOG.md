# Changelog

## 0.2.0 — 2026-08-02

**Breaking: Rack 3 only, Ruby 3.2 or newer.** 0.1.0 declared `rack >= 2.2` and
did not work on Rack 2.

Rack 3 requires response header keys to be lowercase. Rack 2 left the case
alone, and its file server returns `Content-Type`. This endpoint reads that
header to decide whether to inject the `<base>` tag, so on Rack 2 the injection
never fired: the game mounted, served its `index.html`, and then loaded none of
its assets. The fix is the version bound rather than a case-insensitive lookup —
on Rack 3 the lowercase key is a guarantee, so the failure mode stops existing
instead of being defended against.

The floor is `3.0.3`, not `3.0`: `Rack::URLMap` up to 3.0.2 calls `Regexp.new`
with the third argument Ruby 3.2 removed, and URLMap is what backs both
`Rack::Builder#map` and Rails' `mount`.

- Added CI (GitHub Actions): the suite on Ruby 3.2/3.3/3.4, plus a run pinned to
  the oldest Rack the gemspec claims, so the lower bound is tested and not
  guessed. Separate jobs lint, and build-install-require the packaged gem.
- Added [Standard](https://github.com/standardrb/standard); the existing code was
  reformatted to it. No behaviour changed. `standardrb --fix` also rewrote
  `Dir.children(dir).empty?` to `Dir.empty?(dir)` and dropped the redundant
  class from a bare `rescue StandardError`, both of which mean the same thing.
- `required_ruby_version` is now `>= 3.2`. It said 3.1, but the development
  dependencies have needed 3.2 since they were written.

## 0.1.0 — 2026-08-02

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
