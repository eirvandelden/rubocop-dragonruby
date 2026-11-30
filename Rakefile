require "rake/testtask"
require "rubocop/rake_task"

Rake::TestTask.new(:test) do |task|
  task.libs << "test"
  task.test_files = FileList["test/**/*_test.rb"]
end

RuboCop::RakeTask.new(:rubocop)

namespace :rbs do
  desc "Generate sig/ from the inline #: comments (output is git-ignored)"
  task :inline do
    sh "bundle exec rbs-inline --opt-out --output=sig lib"
  end
end

task default: %i[test rubocop]
