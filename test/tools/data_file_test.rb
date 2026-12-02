require "test_helper"
require "tmpdir"
require_relative "../../tools/lib/data_file"

class DataFileTest < Minitest::Test
  ENTRY = { "engine" => "label", "cruby" => %w[3.4.11], "missing" => %w[scan] }.freeze

  def test_store_creates_the_file
    in_tmpdir do |path|
      MrubyMethodsTools::DataFile.new(path).store("7.25", ENTRY)

      assert_equal({ "7.25" => ENTRY }, YAML.safe_load_file(path))
    end
  end

  def test_store_replaces_one_build_and_keeps_the_others
    in_tmpdir do |path|
      file = MrubyMethodsTools::DataFile.new(path)
      file.store("7.25", ENTRY)
      file.store("6.53", ENTRY)
      file.store("7.25", ENTRY.merge("missing" => %w[strftime]))
      data = YAML.safe_load_file(path)

      assert_equal %w[6.53 7.25], data.keys
      assert_equal %w[scan], data["6.53"]["missing"]
      assert_equal %w[strftime], data["7.25"]["missing"]
    end
  end

  def test_store_orders_builds_by_version_not_by_text
    in_tmpdir do |path|
      file = MrubyMethodsTools::DataFile.new(path)
      %w[10.0 7.25 6.53].each { |build| file.store(build, ENTRY) }

      assert_equal %w[6.53 7.25 10.0], YAML.safe_load_file(path).keys
    end
  end

  def test_stored_entry_reads_back_through_engine_build
    in_tmpdir do |path|
      MrubyMethodsTools::DataFile.new(path).store("7.25", ENTRY)
      build = RuboCop::DragonRuby::EngineBuild.fetch("7.25", path: Pathname.new(path))

      assert build.missing?(:scan)
      refute build.missing?(:map)
    end
  end

  private

  def in_tmpdir
    Dir.mktmpdir { |dir| yield File.join(dir, "mruby_methods.yml") }
  end
end
