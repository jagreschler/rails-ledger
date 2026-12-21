require "test_helper"

class CommandShapeTest < ActiveSupport::TestCase
  FORBIDDEN_METHODS = [ :execute, :run, :perform ].freeze
  POSITIONAL_TYPES = [ :req, :opt, :rest ].freeze

  test "every command defines call and takes keyword arguments or none" do
    violations = command_classes.flat_map { |command_class| shape_violations(command_class) }

    assert_equal [], violations
  end

  private
    def command_classes
      pattern = Rails.root.join("app/commands", "**", "*.rb")
      paths = Dir.glob(pattern)
      paths.sort.map { |path| command_class_for(path) }
    end

    def command_class_for(path)
      commands_root = Rails.root.join("app/commands")
      pathname = Pathname.new(path)
      relative = pathname.relative_path_from(commands_root)
      constant_path = relative.to_s.delete_suffix(".rb").camelize
      constant_path.constantize
    end

    def shape_violations(command_class)
      violations = []
      violations.concat(call_violations(command_class))
      violations.concat(forbidden_method_violations(command_class))
      violations.concat(argument_violations(command_class))
      violations
    end

    def call_violations(command_class)
      violations = []
      if instance_defines?(command_class, :call) == false
        violations << "#{command_class.name} must define instance method call"
      end
      if class_defines?(command_class, :call) == false
        violations << "#{command_class.name} must define class method call"
      end
      violations
    end

    def forbidden_method_violations(command_class)
      violations = []
      FORBIDDEN_METHODS.each do |method_name|
        if instance_defines?(command_class, method_name)
          violations << "#{command_class.name} must not define #{method_name}"
        end
        if class_defines?(command_class, method_name)
          violations << "#{command_class.name} must not define .#{method_name}"
        end
      end
      violations
    end

    def argument_violations(command_class)
      violations = []
      initialize_method = command_class.instance_method(:initialize)
      violations.concat(positional_violations(command_class, "#initialize", initialize_method))
      if instance_defines?(command_class, :call)
        call_method = command_class.instance_method(:call)
        violations.concat(positional_violations(command_class, "#call", call_method))
      end
      if class_defines?(command_class, :call)
        class_call = command_class.method(:call)
        violations.concat(positional_violations(command_class, ".call", class_call))
      end
      violations
    end

    def positional_violations(command_class, method_label, method)
      positional = method.parameters.any? { |type, _name| POSITIONAL_TYPES.include?(type) }
      if positional
        [ "#{command_class.name}#{method_label} must take keyword arguments or none" ]
      else
        []
      end
    end

    def instance_defines?(command_class, method_name)
      names = instance_method_names(command_class)
      names.include?(method_name)
    end

    def class_defines?(command_class, method_name)
      singleton = command_class.singleton_class
      names = instance_method_names(singleton)
      names.include?(method_name)
    end

    def instance_method_names(mod)
      mod.instance_methods(false) + mod.private_instance_methods(false) + mod.protected_instance_methods(false)
    end
end
