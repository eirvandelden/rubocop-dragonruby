require_relative "lib/rubocop/dragonruby/version"

Gem::Specification.new do |spec|
  spec.name          = "rubocop-dragonruby"
  spec.version       = RuboCop::DragonRuby::VERSION
  spec.authors       = [ "Etienne van Delden" ]
  spec.homepage      = "https://github.com/eirvandelden/rubocop-dragonruby"
  spec.summary       = "RuboCop cops for Ruby that the DragonRuby engine cannot run"
  spec.description   = "Finds Ruby constructs that DragonRuby's mRuby runtime lacks, before the " \
                       "game crashes at startup, and rewrites them when the replacement is certain."
  spec.license       = "Nonstandard"

  spec.required_ruby_version = ">= 3.4"

  spec.files = Dir["config/**/*.yml", "lib/**/*.rb", "data/**/*.yml", "docs/cops/**/*.md", "README.md"]

  spec.metadata["default_lint_roller_plugin"] = "RuboCop::DragonRuby::Plugin"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.add_dependency "lint_roller", "~> 1.1"
  spec.add_dependency "rubocop", "~> 1.91"
end
