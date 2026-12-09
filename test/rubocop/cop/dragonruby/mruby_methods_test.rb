require "test_helper"
require "tmpdir"

# Lets a test replace the shipped builds without redefining EngineBuild.fetch.
module StubbedBuilds
  class << self
    attr_accessor :table
  end

  def fetch(version, **options)
    StubbedBuilds.table ? StubbedBuilds.table.fetch(version) : super
  end
end
RuboCop::DragonRuby::EngineBuild.singleton_class.prepend(StubbedBuilds)

class MrubyMethodsTest < Minitest::Test
  COP = RuboCop::Cop::DragonRuby::MrubyMethods
  Build = RuboCop::DragonRuby::EngineBuild

  def run_cop(source, options = {})
    CopRunner.run([ COP ], source, cop_config: { "DragonRuby/MrubyMethods" => options })
  end

  def test_reports_a_send_on_the_selector
    offenses = run_cop(%(Time.now.strftime("%Y")\n"a".scan("a"))).offenses

    assert_equal %w[strftime scan], offenses.map { |offense| offense.location.source }
    assert_equal [ 1, 2 ], offenses.map(&:line)
  end

  def test_skips_a_call_on_a_regexp_literal_receiver
    assert_empty run_cop("/a/.match?(s)\n/a/ =~ s").offenses
  end

  def test_skips_a_call_with_a_regexp_literal_first_argument
    assert_empty run_cop("\"a\".scan(/a/)\ns =~ /a/\ns&.match(/a/)").offenses
  end

  def test_reports_a_call_with_a_regexp_literal_second_argument
    assert_equal [ "match" ], names(run_cop("s.match(\"a\", /b/)"))
  end

  def test_reports_a_call_whose_regexp_is_not_a_literal_operand
    source = "\"a\".scan(\"a\")\ns.scan(pattern)\n(/a/).match(s)"

    assert_equal %w[scan scan match], names(run_cop(source))
  end

  def test_reports_a_safe_navigation_send
    offenses = run_cop("obj&.scan(x)").offenses

    assert_equal [ "scan" ], offenses.map { |offense| offense.location.source }
  end

  def test_reports_nothing_for_a_name_the_engine_has
    assert_empty run_cop("[1, 2].map { _1 }").offenses
  end

  def test_message_names_the_build_and_the_method
    message = run_cop("Time.now.strftime(1)").offenses.first.message

    assert_includes message, "DragonRuby 7.25's runtime has no `strftime`. Define it in the game or write it "
    assert_includes message, "another way."
  end

  def test_engine_version_selects_the_build
    builds = { "6.53" => build("6.53", "strftime"), "7.25" => build("7.25", "scan") }
    with_builds(builds) do
      assert_equal [ "scan" ], names(run_cop("a.scan\na.strftime"))
      assert_equal [ "strftime" ], names(run_cop("a.scan\na.strftime", "EngineVersion" => "6.53"))
    end
  end

  def test_a_definition_in_the_linted_file_suppresses_the_offense
    assert_empty run_cop("def scan(pattern); end\n\"a\".scan(\"a\")").offenses
  end

  def test_a_definition_in_a_definition_file_suppresses_the_offense
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "ext.rb"), "def scan(pattern); end")

      assert_empty run_cop("a.scan(1)", "DefinitionPaths" => [ File.join(dir, "*.rb") ]).offenses
    end
  end

  def test_skips_names_owned_by_other_cops
    assert Build.fetch("7.25").missing?(:private_class_method), "the shipped list must name it for this test"
    source = "class A\n  private_class_method :a\n  public_class_method :b\nend"

    assert_empty run_cop(source).offenses
  end

  def test_does_not_autocorrect
    source = "Time.now.strftime(1)\n"

    assert_equal source, CopRunner.run([ COP ], source).corrected
  end

  def test_external_dependency_checksum_follows_definition_files
    Dir.mktmpdir do |dir|
      options = { "DragonRuby/MrubyMethods" => { "DefinitionPaths" => [ File.join(dir, "*.rb") ] } }
      File.write(File.join(dir, "ext.rb"), "def scan; end")
      before = checksum(options)
      File.write(File.join(dir, "ext.rb"), "def strftime; end")

      refute_equal before, checksum(options)
    end
  end

  def test_validate_config_raises_for_an_unknown_engine_version
    options = { "DragonRuby/MrubyMethods" => { "EngineVersion" => "9.9" } }
    cop = COP.new(CopRunner.config(options))

    assert_raises(RuboCop::ValidationError) { cop.validate_config }
  end

  private

  def names(result)
    result.offenses.map { |offense| offense.location.source }
  end

  def build(version, *missing)
    Build.new(version, { "missing" => missing })
  end

  def with_builds(builds)
    StubbedBuilds.table = builds
    yield
  ensure
    StubbedBuilds.table = nil
  end

  def checksum(options)
    COP.new(CopRunner.config(options)).external_dependency_checksum
  end
end
