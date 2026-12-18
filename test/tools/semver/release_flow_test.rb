require_relative "semver_test_helper"

class ReleaseFlowTest < Minitest::Test
  def setup
    @fixture = GitFixture.new
    @runner = FakeRunner.new(@fixture.dir)
    write_stamped_files(@fixture, "1.2.3")
    @fixture.commit("Baseline")
    @fixture.tag("1.2.3")
    @fixture.push
  end

  def teardown
    @fixture.cleanup
  end

  def test_minor_fragment_releases_next_minor_tag_and_release
    @fixture.branch("feature")
    @fixture.write("changelog.d/feature.md", fragment_text("minor", "### Added\n- Shiny.\n"))
    @fixture.commit("Add shiny")
    @fixture.checkout("main")
    @fixture.merge("feature")
    @fixture.push

    Dir.chdir(@fixture.dir) do
      Semver::Release.pending(repository: Semver::Repository.new(runner: @runner), today: Date.new(2026, 2, 3)).cut
    end

    assert_released_files("1.3.0", "1.3")
    assert_includes @fixture.read("CHANGELOG.md"), "## 1.3.0 - 2026-02-03\n\n### Added\n- Shiny."
    assert_equal "### Added\n- Shiny.", @runner.releases["1.3.0"]
    assert_equal remote_commit("1.3.0"), remote_commit("1")
    refute_path_exists File.join(@fixture.dir, "changelog.d/feature.md")
  end

  private

  def assert_released_files(version, major_minor)
    assert_includes @fixture.read(VERSION_PATH), %(VERSION = "#{version}" #: String)
    assert_includes @fixture.read("Gemfile.lock"), format(LOCK_LINE, "    ", version)
    assert_includes @fixture.read("Gemfile.lock"), format(LOCK_LINE, "  ", version)
    assert_includes @fixture.read("config/default.yml"), %(VersionAdded: "#{major_minor}")
    assert_includes @fixture.read("README.md"), format(README_PIN, version)
  end

  # The commit a tag on the fixture's origin points at.
  def remote_commit(tag)
    @fixture.git(@fixture.dir, "ls-remote", "origin", "refs/tags/#{tag}", "refs/tags/#{tag}^{}").lines.last.split.first
  end
end
