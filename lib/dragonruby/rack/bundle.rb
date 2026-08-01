require "fileutils"

module DragonRuby
  module Rack
    # Puts a published HTML5 export where the app can serve it.
    #
    # This is the step that used to be three shell lines, one of which was
    # `rm -rf` against a path typed by hand. Replacing the directory rather than
    # unpacking over it is not optional — a file deleted between two versions
    # would otherwise stay behind and be served forever. So the delete has to
    # happen, and the only useful thing to do about it is to refuse to delete
    # anything that is not already a bundle.
    module Bundle
      class Error < StandardError; end

      # What every DragonRuby HTML5 export has in it, and what a directory must
      # therefore look like before this is willing to erase it.
      MARKER = "index.html"

      class << self
        # Unpacks +zip+ into +into+, replacing whatever bundle is there.
        #
        # Refuses when +into+ exists but holds no index.html: that is either the
        # wrong path or something that is not a bundle, and both are worth an
        # error rather than a deletion. Pass force: true to say you meant it.
        def install(zip, into, force: false)
          zip = File.expand_path(zip.to_s)
          into = File.expand_path(into.to_s)

          raise Error, "no such zip: #{zip}" unless File.file?(zip)

          guard_destination(into, force: force)

          FileUtils.rm_rf(into)
          FileUtils.mkdir_p(into)
          unzip(zip, into)
          verify(into)

          into
        end

        private

        def guard_destination(into, force:)
          return if force
          return unless File.exist?(into)

          unless File.directory?(into)
            raise Error, "#{into} exists and is not a directory"
          end

          return if File.exist?(File.join(into, MARKER))
          return if Dir.children(into).empty?

          raise Error, <<~MESSAGE.strip
            #{into} is not empty and holds no #{MARKER}, so it does not look like
            a game bundle. Refusing to delete it. Pass force: true (or
            FORCE=1 to the rake task) if this really is the right directory.
          MESSAGE
        end

        # Shelling out to unzip keeps rubyzip out of the dependency list for a
        # step that runs once per release on a developer machine. If it is ever
        # needed somewhere without unzip, that is the moment to reconsider —
        # not before.
        def unzip(zip, into)
          ok = system("unzip", "-q", zip, "-d", into)
          raise Error, "unzip failed for #{zip}" unless ok
        end

        # A zip that unpacked without error can still be the wrong zip. Both
        # halves of a DragonRuby export have to be there or the game shows a
        # blank page in production and nowhere else.
        def verify(into)
          unless File.exist?(File.join(into, MARKER))
            raise Error, "no #{MARKER} in the unpacked bundle at #{into}"
          end

          return if Dir.glob(File.join(into, "**", "*.wasm")).any?

          raise Error, "no .wasm in the unpacked bundle at #{into} — is this an HTML5 export?"
        end
      end
    end
  end
end
