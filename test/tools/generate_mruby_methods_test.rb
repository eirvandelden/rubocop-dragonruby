require "test_helper"
require "open3"
require "tmpdir"
require_relative "../../tools/lib/data_file"

class GenerateMrubyMethodsTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  SCRIPT = File.join(ROOT, "tools", "generate_mruby_methods")
  VERSION_TXT = "date: Tue Apr 7 19:56:34 CDT 2026\ngit: 24ca6faf23813da428b4b1010dcb546a444510ea\n".freeze

  def test_writes_the_build_entry_from_a_fake_engine_and_the_host_ruby
    in_workspace(engine_writes: "map\nto_s") do |space|
      old = { "engine" => "old", "cruby" => [], "missing" => [ "x" ] }
      MrubyMethodsTools::DataFile.new(space.data).store("6.53", old)
      _out, err, status = generate(space)
      data = YAML.safe_load_file(space.data)

      assert_predicate status, :success?, err
      assert_equal "7 Apr 2026, git 24ca6faf", data["7.25"]["engine"]
      assert_equal [ RUBY_VERSION ], data["7.25"]["cruby"]
      assert_includes data["7.25"]["missing"], "scan"
      refute_includes data["7.25"]["missing"], "map"
      assert_equal [ "x" ], data["6.53"]["missing"]
    end
  end

  def test_removes_the_probe_output
    in_workspace(engine_writes: "map") do |space|
      Dir.mkdir(File.join(space.probe, "logs"))
      generate(space)

      assert_empty Dir.children(space.probe) & %w[methods.txt logs errors]
    end
  end

  def test_exits_non_zero_when_the_engine_writes_no_list
    in_workspace(engine_writes: nil) do |space|
      _out, err, status = generate(space)

      refute_predicate status, :success?
      assert_includes err, "DragonRuby wrote no list of methods."
      refute_path_exists space.data
    end
  end

  def test_fails_on_a_stale_list_when_the_engine_writes_nothing
    in_workspace(engine_writes: nil) do |space|
      File.write(File.join(space.probe, "methods.txt"), "stale")
      _out, _err, status = generate(space)

      refute_predicate status, :success?
      refute_path_exists space.data
    end
  end

  def test_exits_with_a_message_when_the_engine_has_no_version_file
    in_workspace(engine_writes: "map") do |space|
      File.delete(File.join(space.dir, "VERSION.txt"))
      _out, err, status = generate(space)

      refute_predicate status, :success?
      assert_includes err, "generate_mruby_methods: no VERSION.txt beside the engine"
      refute_includes err, "from "
    end
  end

  def test_exits_with_a_message_when_the_version_file_lacks_date_or_git
    in_workspace(engine_writes: "map") do |space|
      File.write(File.join(space.dir, "VERSION.txt"), "nothing useful\n")
      _out, err, status = generate(space)

      refute_predicate status, :success?
      assert_includes err, "generate_mruby_methods: VERSION.txt has no date: or git: line"
      refute_includes err, "from "
    end
  end

  def test_host_names_ignore_a_rubyopt_require
    in_workspace(engine_writes: "map") do |space|
      hook = File.join(space.dir, "hook.rb")
      File.write(hook, "class Object; def injected_by_rubyopt; end; end")
      _out, err, status = generate(space, "RUBYOPT" => "-r#{hook}")

      assert_predicate status, :success?, err
      refute_includes YAML.safe_load_file(space.data)["7.25"]["missing"], "injected_by_rubyopt"
    end
  end

  private

  def in_workspace(engine_writes:)
    Dir.mktmpdir do |dir|
      probe = File.join(dir, "probe")
      FileUtils.cp_r(File.join(ROOT, "tools", "mruby_probe"), probe)
      engine = fake_engine(dir, engine_writes)
      yield Space.new(dir, engine, probe, File.join(dir, "mruby_methods.yml"))
    end
  end

  def fake_engine(dir, names)
    File.write(File.join(dir, "VERSION.txt"), VERSION_TXT)
    path = File.join(dir, "dragonruby")
    body = names ? "printf '#{names}' > \"$1/methods.txt\"" : "true"
    File.write(path, "#!/bin/sh\n#{body}\n")
    File.chmod(0o755, path)
    path
  end

  Space = Struct.new(:dir, :engine, :probe, :data)

  def generate(space, env = {})
    Open3.capture3(env, RbConfig.ruby, SCRIPT, "--build", "7.25", "--engine", space.engine, "--ruby", RbConfig.ruby,
                   "--probe", space.probe, "--data", space.data)
  end
end
