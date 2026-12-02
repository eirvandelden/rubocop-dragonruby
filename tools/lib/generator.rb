require "fileutils"
require "open3"
require_relative "missing_method_list"
require_relative "data_file"

module MrubyMethodsTools
  # Runs the probe on a DragonRuby engine and on host CRubies, and stores the resulting build entry.
  class Generator
    Error = Class.new(StandardError)

    #: (build: String, engine: String, rubies: Array[String], probe: String, data: String) -> void
    def initialize(build:, engine:, rubies:, probe:, data:)
      @build = build
      @engine = File.expand_path(engine)
      @rubies = rubies
      @probe = File.expand_path(probe)
      @data = data
    end

    #: () -> void
    def run
      engine = engine_names
      cruby = @rubies.to_h { |ruby| host_names(ruby) }
      entry = MissingMethodList.new(engine: engine, cruby: cruby).entry(label)
      DataFile.new(@data).store(@build, entry)
    end

    private

    # The engine runs from its own folder with the probe folder as argument, as the gist's script does.
    #: () -> Array[String]
    def engine_names
      list = File.join(@probe, "methods.txt")
      FileUtils.rm_f(list)
      Open3.capture2e(@engine, @probe, chdir: File.dirname(@engine))
      raise Error, "DragonRuby wrote no list of methods." unless File.exist?(list)

      File.readlines(list, chomp: true).reject(&:empty?)
    ensure
      FileUtils.rm_rf(%w[methods.txt logs errors].map { |name| File.join(@probe, name) })
    end

    # A cleared environment, so RUBYOPT, RUBYLIB and Bundler never add names.
    #: (String) -> [String, Array[String]]
    def host_names(ruby)
      script = File.join(@probe, "cruby_names.rb")
      out, status = Open3.capture2(ruby, "--disable-gems", script, unsetenv_others: true)
      raise Error, "#{ruby} failed to list its names." unless status.success?

      version, *names = out.lines(chomp: true)
      [ version, names ]
    end

    # "7 Apr 2026, git 24ca6faf" from the engine's VERSION.txt.
    #: () -> String
    def label
      text = version_text
      date = text[/^date: (.+)$/, 1]
      git = text[/^git: (\h{8})/, 1]
      raise Error, "VERSION.txt has no date: or git: line." unless date && git

      _weekday, month, day, _time, _zone, year = date.split
      "#{day} #{month} #{year}, git #{git}"
    end

    #: () -> String
    def version_text
      File.read(File.join(File.dirname(@engine), "VERSION.txt"))
    rescue SystemCallError
      raise Error, "no VERSION.txt beside the engine."
    end
  end
end
