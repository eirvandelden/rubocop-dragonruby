require_relative "semver_test_helper"

class ChangelogFileTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def test_changelog_has_the_retro_sections_newest_first
    headings = File.read(File.join(ROOT, "CHANGELOG.md")).scan(/^## .*$/).first(4)

    assert_equal [ "## 0.3.0 - 2026-12-09", "## 0.2.0 - 2026-12-03", "## 0.1.1 - 2026-12-01",
                   "## 0.1.0 - 2026-12-01" ], headings
  end

  def test_version_added_matches_the_release_that_added_each_cop
    config = YAML.safe_load_file(File.join(ROOT, "config/default.yml"))

    assert_equal "0.2", config.dig("DragonRuby/MrubyMethods", "VersionAdded")
    assert_equal "0.3", config.dig("DragonRuby/NoRegexp", "VersionAdded")
  end
end
