require "tmpdir"

RSpec.describe DragonRuby::Rack::Bundle do
  # Built rather than committed: a zip in the repo is a binary nobody can read
  # in a diff, and the thing under test is what happens to a directory.
  def make_zip(dir, files)
    source = File.join(dir, "src")
    files.each do |path, contents|
      full = File.join(source, path)
      FileUtils.mkdir_p(File.dirname(full))
      File.write(full, contents)
    end
    zip = File.join(dir, "export.zip")
    Dir.chdir(source) { system("zip", "-qr", zip, ".") or raise "zip failed" }
    zip
  end

  def full_export
    {"index.html" => "<html><head></head></html>",
     "gamedata/dragonruby-wasm.wasm" => "\0asm\1\0\0\0"}
  end

  around do |example|
    Dir.mktmpdir { |dir|
      @dir = dir
      example.run
    }
  end

  attr_reader :dir

  it "unpacks an export into a fresh directory" do
    into = File.join(dir, "games", "underwater")

    described_class.install(make_zip(dir, full_export), into)

    expect(File.exist?(File.join(into, "index.html"))).to be(true)
    expect(File.exist?(File.join(into, "gamedata/dragonruby-wasm.wasm"))).to be(true)
  end

  # The reason the destination is replaced and not unpacked over: a file that
  # existed in the old version and not in the new one would otherwise sit there
  # and be served for good.
  it "leaves nothing of the previous version behind" do
    into = File.join(dir, "games", "underwater")
    FileUtils.mkdir_p(into)
    File.write(File.join(into, "index.html"), "old")
    File.write(File.join(into, "gone-in-the-new-version.js"), "stale")

    described_class.install(make_zip(dir, full_export), into)

    expect(File.exist?(File.join(into, "gone-in-the-new-version.js"))).to be(false)
    expect(File.read(File.join(into, "index.html"))).to include("<html>")
  end

  describe "refusing to delete the wrong thing" do
    # The step this replaces was `rm -rf <path typed by hand>`. A path that is
    # not a bundle is either a typo or someone's source tree, and neither is
    # worth being helpful about.
    it "will not erase a directory that holds no index.html" do
      into = File.join(dir, "important")
      FileUtils.mkdir_p(into)
      File.write(File.join(into, "thesis.tex"), "years of work")

      expect { described_class.install(make_zip(dir, full_export), into) }
        .to raise_error(described_class::Error, /does not look like/)
      expect(File.exist?(File.join(into, "thesis.tex"))).to be(true)
    end

    it "does it anyway when told to" do
      into = File.join(dir, "important")
      FileUtils.mkdir_p(into)
      File.write(File.join(into, "thesis.tex"), "years of work")

      described_class.install(make_zip(dir, full_export), into, force: true)

      expect(File.exist?(File.join(into, "thesis.tex"))).to be(false)
      expect(File.exist?(File.join(into, "index.html"))).to be(true)
    end

    it "treats an empty directory as fair game" do
      into = File.join(dir, "games", "underwater")
      FileUtils.mkdir_p(into)

      expect { described_class.install(make_zip(dir, full_export), into) }.not_to raise_error
    end
  end

  describe "checking what it unpacked" do
    it "rejects a zip that is not there" do
      expect { described_class.install(File.join(dir, "nope.zip"), File.join(dir, "games")) }
        .to raise_error(described_class::Error, /no such zip/)
    end

    # A desktop export unzips perfectly well and then serves nothing. Catching
    # it here beats finding out from a blank page in production.
    it "rejects an export with no wasm in it" do
      zip = make_zip(dir, "index.html" => "<html></html>", "Underwater.app/x" => "binary")

      expect { described_class.install(zip, File.join(dir, "games", "underwater")) }
        .to raise_error(described_class::Error, /no \.wasm/)
    end

    it "rejects an export with no index.html" do
      zip = make_zip(dir, "gamedata/dragonruby-wasm.wasm" => "\0asm")

      expect { described_class.install(zip, File.join(dir, "games", "underwater")) }
        .to raise_error(described_class::Error, /no index\.html/)
    end
  end
end
