require "test_helper"
require "tmpdir"

class EngineBuildTest < Minitest::Test
  Build = RuboCop::DragonRuby::EngineBuild

  def test_fetch_returns_a_build_that_lacks_a_listed_name
    with_data("7.25" => { "missing" => %w[scan] }) do |path|
      assert Build.fetch("7.25", path: path).missing?(:scan)
    end
  end

  def test_missing_is_false_for_an_unlisted_name
    with_data("7.25" => { "missing" => %w[scan] }) do |path|
      refute Build.fetch("7.25", path: path).missing?(:map)
    end
  end

  def test_to_s_is_the_version
    with_data("7.25" => { "missing" => [] }) do |path|
      assert_equal "7.25", Build.fetch("7.25", path: path).to_s
    end
  end

  def test_fetch_of_unknown_version_raises_validation_error_naming_shipped_builds
    error = assert_raises(RuboCop::ValidationError) { Build.fetch("9.9") }

    assert_equal 'Unknown DragonRuby EngineVersion "9.9". Shipped builds: 6.53, 7.25.', error.message
  end

  def test_shipped_data_has_builds_6_53_and_7_25_with_labels_and_cruby_versions
    data = YAML.safe_load_file(RuboCop::DragonRuby::MRUBY_METHODS)

    assert_equal %w[6.53 7.25], data.keys
    data.each_value do |entry|
      assert_match(/\A\d+ \w+ 2026, git \h{8}\z/, entry["engine"])
      assert_equal %w[3.4.11 4.0.10], entry["cruby"]
    end
  end

  def test_shipped_lists_are_sorted_unique_and_hold_no_double_underscore_names
    YAML.safe_load_file(RuboCop::DragonRuby::MRUBY_METHODS).each_value do |entry|
      names = entry["missing"]

      refute_empty names
      assert_equal names.sort.uniq, names
      refute(names.any? { |name| name.start_with?("__") })
    end
  end

  private

  def with_data(data)
    Dir.mktmpdir do |dir|
      path = Pathname.new(dir).join("data.yml")
      path.write(data.to_yaml)
      yield path
    end
  end
end
