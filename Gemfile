source "https://rubygems.org"

gemspec

gem "rake", "~> 13.0"
gem "rspec", "~> 3.13"
gem "rack-test", "~> 2.1"
gem "rubocop-rails-omakase", require: false

# CI pins this to the floor of the range the gemspec claims, so the lower bound
# is something the suite has actually run against. 0.1.0 shipped a bound that
# was never tested and turned out to be wrong.
#
# to_s.empty? and not just a truthiness check: a matrix axis that is not set
# reaches the job as RACK_VERSION="", and an empty string is true in Ruby, so
# the plain runs asked for `gem "rack", ""` and failed to resolve.
rack_version = ENV["RACK_VERSION"].to_s
gem "rack", rack_version unless rack_version.empty?

# Only so the railtie and the generator can be exercised in the suite. Not a
# dependency of the gem itself — see the note in the gemspec.
gem "railties", "~> 8.0"
