require_relative "semver_test_helper"

class SurfaceCliTest < Minitest::Test
  SCRIPT = File.expand_path("../../../tools/semver/bin/surface", __dir__)
  COP = "DragonRuby/Thing:\n  Description: \"d\"\n  Enabled: true\n".freeze

  def setup
    @fixture = GitFixture.new
    @fixture.branch("work")
  end

  def teardown
    @fixture.cleanup
  end

  def surface
    env = { "RUBYOPT" => nil, "BUNDLE_GEMFILE" => nil, "BUNDLE_BIN_PATH" => nil }
    Open3.capture3(env, RbConfig.ruby, "--disable-gems", SCRIPT, "--base", "main", "--head", "work",
chdir: @fixture.dir)
  end

  def add_cop(level)
    @fixture.write("config/default.yml", COP)
    @fixture.write("changelog.d/work.md", fragment_text(level))
    @fixture.commit("Add a cop")
  end

  def test_added_cop_with_patch_exits_one_and_names_the_rule
    add_cop("patch")
    out, _err, status = surface

    assert_equal 1, status.exitstatus
    assert_match(/config\/default\.yml.*needs at least minor/, out)
  end

  def test_added_cop_with_minor_exits_zero
    add_cop("minor")
    out, err, status = surface

    assert_predicate status, :success?, err
    assert_match(/Declared level: minor/, out)
  end

  def test_deleted_pending_fragment_exits_one
    @fixture.checkout("main")
    @fixture.write("changelog.d/old.md", fragment_text("minor"))
    @fixture.commit("Pending")
    @fixture.checkout("work")
    @fixture.git(@fixture.dir, "merge", "-q", "main")
    @fixture.remove("changelog.d/old.md")
    @fixture.commit("Delete it")
    out, _err, status = surface

    assert_equal 1, status.exitstatus
    assert_match(/changelog\.d\/old\.md.*deleted/, out)
  end
end
