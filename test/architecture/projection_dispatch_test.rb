require "test_helper"
require "prism"

class ProjectionDispatchTest < ActiveSupport::TestCase
  test "every projection dispatches event types through HANDLERS" do
    violations = projection_paths.flat_map { |path| dispatch_violations(path) }

    assert_equal [], violations
  end

  private
    def projection_paths
      pattern = Rails.root.join("app/projections", "**", "*.rb")
      paths = Dir.glob(pattern)
      paths.sort
    end

    def dispatch_violations(path)
      projection_class = projection_class_for(path)
      violations = []
      violations.concat(handlers_violations(projection_class))
      violations.concat(handler_target_violations(projection_class))
      violations.concat(event_type_branch_violations(path, projection_class))
      violations
    end

    def projection_class_for(path)
      projections_root = Rails.root.join("app/projections")
      pathname = Pathname.new(path)
      relative = pathname.relative_path_from(projections_root)
      constant_path = relative.to_s.delete_suffix(".rb").camelize
      constant_path.constantize
    end

    def handlers_violations(projection_class)
      if projection_class.const_defined?(:HANDLERS, false) == false
        return [ "#{projection_class.name} must define HANDLERS" ]
      end

      handlers = projection_class.const_get(:HANDLERS)
      violations = []
      if handlers.is_a?(Hash) == false
        violations << "#{projection_class.name}::HANDLERS must be a Hash"
      end
      if handlers.frozen? == false
        violations << "#{projection_class.name}::HANDLERS must be frozen"
      end
      violations.concat(handler_key_violations(projection_class, handlers))
      violations
    end

    def handler_key_violations(projection_class, handlers)
      if handlers.is_a?(Hash) == false
        return []
      end

      keys = handlers.keys
      if keys.empty?
        return [ "#{projection_class.name}::HANDLERS must have keys" ]
      end

      keys.filter_map { |key| handler_key_violation(projection_class, key) }
    end

    def handler_key_violation(projection_class, key)
      if key.is_a?(String) == false
        return "#{projection_class.name}::HANDLERS keys must be strings"
      end
      if key.blank?
        "#{projection_class.name}::HANDLERS keys must be non-empty"
      end
    end

    def handler_target_violations(projection_class)
      if projection_class.const_defined?(:HANDLERS, false) == false
        return []
      end

      handlers = projection_class.const_get(:HANDLERS)
      if handlers.is_a?(Hash) == false
        return []
      end

      handlers.values.filter_map { |handler| handler_target_violation(projection_class, handler) }
    end

    def handler_target_violation(projection_class, handler)
      if valid_handler?(projection_class, handler)
        nil
      else
        "#{projection_class.name}::HANDLERS has an invalid handler #{handler.inspect}"
      end
    end

    def valid_handler?(projection_class, handler)
      if handler.is_a?(Symbol)
        instance_defines?(projection_class, handler)
      else
        handler.respond_to?(:call)
      end
    end

    def event_type_branch_violations(path, projection_class)
      source = File.read(path)
      parsed = Prism.parse(source)
      tree = parsed.value
      if event_type_branch?(tree)
        [ "#{projection_class.name} must not branch on event_type with if, elsif, or case" ]
      else
        []
      end
    end

    def event_type_branch?(node)
      if branch_node?(node) && condition_mentions_event_type?(node)
        return true
      end

      children = node.compact_child_nodes
      children.any? { |child| event_type_branch?(child) }
    end

    def branch_node?(node)
      node.is_a?(Prism::IfNode) || node.is_a?(Prism::UnlessNode) || node.is_a?(Prism::CaseNode)
    end

    def condition_mentions_event_type?(node)
      predicate = node.predicate
      if predicate.nil?
        return false
      end

      slice = predicate.slice
      slice.include?("event_type")
    end

    def instance_defines?(projection_class, method_name)
      names = projection_class.instance_methods(false) +
        projection_class.private_instance_methods(false) +
        projection_class.protected_instance_methods(false)
      names.include?(method_name)
    end
end
