require "app/core_names.rb"

#: (untyped) -> void
def tick(args)
  args.gtk.write_file("methods.txt", CoreNames.list.join("\n"))
  args.gtk.request_quit
end
