require "pathname"

module RuboCop
  # Cops for Ruby that DragonRuby's mRuby runtime cannot run.
  module DragonRuby
    PROJECT_ROOT = Pathname.new(__dir__).join("../..").expand_path #: Pathname
    CONFIG_DEFAULT = PROJECT_ROOT.join("config", "default.yml").freeze #: Pathname
  end
end
