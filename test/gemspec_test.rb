require "test_helper"

class GemspecTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)

  def test_gem_ships_the_data_file
    spec = Gem::Specification.load(File.join(ROOT, "rubocop-dragonruby.gemspec"))

    assert_includes spec.files, "data/mruby_methods.yml"
  end

  def test_gem_does_not_ship_the_maintainer_tooling
    spec = Gem::Specification.load(File.join(ROOT, "rubocop-dragonruby.gemspec"))

    assert_empty spec.files.grep(%r{\Atools/})
  end

  # Regression guard: the files list is an allow-list, so changelog fragments never ship.
  def test_gem_does_not_ship_changelog_fragments
    spec = Gem::Specification.load(File.join(ROOT, "rubocop-dragonruby.gemspec"))

    assert_empty spec.files.grep(%r{\Achangelog\.d/})
  end
end
