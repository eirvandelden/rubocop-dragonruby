require_relative "semver_test_helper"

class CheckTest < Minitest::Test
  CONFIG = "config/default.yml".freeze
  COP = "DragonRuby/Thing:\n  Description: \"d\"\n  Enabled: true\n".freeze

  def setup
    @fixture = GitFixture.new
    @fixture.branch("work")
  end

  def teardown
    @fixture.cleanup
  end

  def check
    Semver::Check.between(base: "main", head: "work", dir: @fixture.dir)
  end

  def breaking_pr(level)
    @fixture.write(CONFIG, COP)
    @fixture.write("changelog.d/work.md", fragment_text(level)) if level
    @fixture.commit("Add a cop")
  end

  def test_added_cop_fails_with_patch_and_passes_with_minor
    breaking_pr("patch")

    refute_predicate check.verdict, :passed?
    assert_match(/#{Regexp.escape(CONFIG)}.*needs at least minor/, check.verdict.lines.join)
    @fixture.write("changelog.d/work.md", fragment_text("minor"))
    @fixture.commit("Raise to minor")

    assert_predicate check.verdict, :passed?
  end

  def test_description_doc_and_test_changes_pass_without_a_fragment
    @fixture.write(CONFIG, COP)
    @fixture.commit("Base cop")
    @fixture.checkout("main")
    @fixture.merge("work")
    @fixture.branch("work2")
    @fixture.write(CONFIG, COP.sub('"d"', '"a new description"'))
    @fixture.write("docs/cops/thing.md", "doc\n")
    @fixture.write("test/thing_test.rb", "# test\n")
    @fixture.commit("Describe")
    verdict = Semver::Check.between(base: "main", head: "work2", dir: @fixture.dir).verdict

    assert_predicate verdict, :passed?
  end

  def test_non_ascii_fragment_name_is_checked_like_any_other
    @fixture.write("changelog.d/café.md", "---\nlevel: patch\n---\n### Fixed\n- x\n### Upgrading\n1. Run y\n")
    @fixture.commit("Unicode fragment")

    assert_raises(ArgumentError) { check.verdict }
  end

  def test_minor_fragment_passes_for_an_added_cop
    breaking_pr("minor")

    assert_predicate check.verdict, :passed?
  end

  def test_no_fragment_and_no_findings_passes
    @fixture.write("README.md", "docs\n")
    @fixture.commit("Docs")

    assert_predicate check.verdict, :passed?
    assert_equal Semver::Level::PATCH, check.declared
  end

  def test_pending_fragment_on_base_does_not_authorize_a_patch_pr
    @fixture.checkout("main")
    @fixture.write("changelog.d/old.md", fragment_text("major"))
    @fixture.commit("Pending major on main")
    @fixture.checkout("work")
    @fixture.git(@fixture.dir, "merge", "-q", "main")
    breaking_pr(nil)

    refute_predicate check.verdict, :passed?
  end

  def test_nested_fragment_path_is_refused
    @fixture.write(CONFIG, COP)
    @fixture.write("changelog.d/feature/work.md", fragment_text("major"))
    @fixture.commit("Nested fragment")

    error = assert_raises(ArgumentError) { check.verdict }
    assert_match(%r{changelog\.d/feature/work\.md.*changelog\.d/<slug>\.md}, error.message)
  end

  def pending_major_on_main
    @fixture.checkout("main")
    @fixture.write("changelog.d/old.md", fragment_text("major"))
    @fixture.commit("Pending major on main")
    @fixture.checkout("work")
    @fixture.git(@fixture.dir, "merge", "-q", "main")
  end

  def test_deleting_a_pending_fragment_is_a_problem
    pending_major_on_main
    @fixture.remove("changelog.d/old.md")
    @fixture.commit("Drop the pending fragment")

    assert_match(%r{changelog\.d/old\.md.*deleted}, check.fragment_problems.join)
  end

  def test_lowering_a_pending_fragment_is_a_problem
    pending_major_on_main
    @fixture.write("changelog.d/old.md", fragment_text("patch"))
    @fixture.commit("Lower the pending fragment")

    assert_match(%r{changelog\.d/old\.md.*major.*patch}, check.fragment_problems.join)
  end

  def test_raising_a_pending_fragment_is_no_problem
    @fixture.checkout("main")
    @fixture.write("changelog.d/old.md", fragment_text("patch"))
    @fixture.commit("Pending patch on main")
    @fixture.checkout("work")
    @fixture.git(@fixture.dir, "merge", "-q", "main")
    @fixture.write("changelog.d/old.md", fragment_text("minor"))
    @fixture.commit("Raise the pending fragment")

    assert_empty check.fragment_problems
  end

  def test_upgrading_added_to_a_pending_minor_fragment_is_a_problem
    @fixture.checkout("main")
    @fixture.write("changelog.d/old.md", fragment_text("minor"))
    @fixture.commit("Pending minor on main")
    @fixture.checkout("work")
    @fixture.git(@fixture.dir, "merge", "-q", "main")
    @fixture.write("changelog.d/old.md", fragment_text("minor", "### Upgrading\n1. Run x\n"))
    @fixture.commit("Add upgrading steps")

    assert_match(%r{changelog\.d/old\.md.*Upgrading.*major}, check.fragment_problems.join)
  end

  def test_no_problem_without_touching_pending_fragments
    breaking_pr("major")

    assert_empty check.fragment_problems
  end

  def test_override_in_the_fragment_passes
    @fixture.write(CONFIG, COP)
    @fixture.write("changelog.d/work.md",
"---\nlevel: patch\noverrides:\n  cops: internal cop\n  cop_options: internal cop\n---\n### Fixed\n- x\n")
    @fixture.commit("Override")

    assert_predicate check.verdict, :passed?
  end
end
