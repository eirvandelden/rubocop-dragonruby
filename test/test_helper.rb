$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "rubocop-dragonruby"
require "minitest/autorun"
require_relative "support/cop_runner"
