# Lists the method names of the core classes on the runtime that runs it. It runs on DragonRuby's
# mRuby and on CRuby, so it uses only what both have. Ported from MatheusRich's mruby_probe_main.rb.
module CoreNames
  CLASSES = %w[
    BasicObject Object Kernel Module Class Comparable Enumerable Array Hash String Symbol Integer
    Float Numeric Range Proc NilClass TrueClass FalseClass Math Struct Exception Time
  ].freeze #: Array[String]
  LISTS = %i[
    instance_methods private_instance_methods methods private_methods singleton_methods
  ].freeze #: Array[Symbol]

  # Sorted, unique method names over `LISTS` of every class in `CLASSES` that exists.
  #: () -> Array[String]
  def self.list
    CLASSES.flat_map { |name| defined_names(name) }.map(&:to_s).uniq.sort
  end

  #: (String) -> Array[Symbol]
  def self.defined_names(name)
    Object.const_defined?(name) ? names_of(Object.const_get(name)) : []
  end

  #: (Module) -> Array[Symbol]
  def self.names_of(core)
    LISTS.select { |list| core.respond_to?(list) }.flat_map { |list| core.__send__(list) }
  end
end
