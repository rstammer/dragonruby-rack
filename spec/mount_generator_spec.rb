require "tmpdir"
require "generators/dragonruby/mount/mount_generator"

RSpec.describe DragonRuby::Generators::MountGenerator do
  around do |example|
    Dir.mktmpdir { |dir|
      @dir = dir
      example.run
    }
  end

  attr_reader :dir

  def routes_file
    File.join(dir, "config", "routes.rb")
  end

  def write_routes(body = "Rails.application.routes.draw do\n  get \"up\" => \"rails/health#show\"\nend\n")
    FileUtils.mkdir_p(File.dirname(routes_file))
    File.write(routes_file, body)
  end

  def generate(*args)
    original = $stdout
    $stdout = StringIO.new
    described_class.start(args, destination_root: dir)
    $stdout.string
  ensure
    $stdout = original
  end

  it "mounts the game inside the routes block" do
    write_routes

    generate("underwater")

    expect(File.read(routes_file)).to include(
      %(mount DragonRuby::Rack::Game.new(Rails.root.join("games/underwater")) => "/underwater")
    )
  end

  it "creates the directory the bundle goes into" do
    write_routes

    generate("underwater")

    expect(File.directory?(File.join(dir, "games", "underwater"))).to be(true)
  end

  # Running a generator twice is normal — someone re-runs it after a failure,
  # or forgets it was already run. Two mounts on one path is a routing error
  # that only shows up at boot.
  it "does not mount the same path twice" do
    write_routes

    generate("underwater")
    generate("underwater")

    expect(File.read(routes_file).scan("mount DragonRuby::Rack::Game").length).to eq(1)
  end

  it "takes a different directory and mount path" do
    write_routes

    generate("underwater", "--path=vendor/games/uw", "--at=/spiele/underwater")

    expect(File.read(routes_file)).to include(
      %(mount DragonRuby::Rack::Game.new(Rails.root.join("vendor/games/uw")) => "/spiele/underwater")
    )
  end

  # Being run outside a Rails app, or in one whose routes live somewhere
  # unusual, is not a reason to blow up — it is a reason to say what to paste.
  it "says what to write when there is no routes.rb" do
    output = generate("underwater")

    expect(output).to include("config/routes.rb not found")
    expect(output).to include("mount DragonRuby::Rack::Game")
  end
end
