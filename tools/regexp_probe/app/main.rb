require "app/regexp_cases.rb"

#: (untyped) -> void
def tick(args)
  args.gtk.write_file("results.txt", RegexpCases.results.join("\n"))
  args.gtk.request_quit
end
