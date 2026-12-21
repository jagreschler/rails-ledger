require "test_helper"
require "prism"

class EventsHaveListenersTest < ActiveSupport::TestCase
  test "every domain event is published by a command and handled by a projection" do
    defined_types = defined_event_types
    published_types = published_event_types
    handled_types = handled_event_types
    violations = []
    violations.concat(unpublished_constant_violations(defined_types, published_types))
    violations.concat(unhandled_constant_violations(defined_types, handled_types))
    violations.concat(unpublished_handler_violations(handled_types, published_types))

    assert_equal [], violations
  end

  private
    def defined_event_types
      names = DomainEvent.constants.select { |name| name.start_with?("EVENT_") }
      names.sort.map { |name| DomainEvent.const_get(name) }
    end

    def published_event_types
      paths = command_paths
      types = paths.flat_map { |path| event_constants_in(path) }
      types.uniq.sort
    end

    def handled_event_types
      classes = projection_classes
      types = classes.flat_map { |projection_class| projection_class.handled_event_types }
      types.uniq.sort
    end

    def unpublished_constant_violations(defined_types, published_types)
      missing = defined_types - published_types
      missing.map { |event_type| "#{event_type} is not published by any command in app/commands/" }
    end

    def unhandled_constant_violations(defined_types, handled_types)
      missing = defined_types - handled_types
      missing.map { |event_type| "#{event_type} is not handled by any projection in app/projections/" }
    end

    def unpublished_handler_violations(handled_types, published_types)
      missing = handled_types - published_types
      missing.map { |event_type| "#{event_type} is handled by a projection but not published by any command in app/commands/" }
    end

    def command_paths
      pattern = Rails.root.join("app/commands", "**", "*.rb")
      paths = Dir.glob(pattern)
      paths.sort
    end

    def event_constants_in(path)
      source = File.read(path)
      parsed = Prism.parse(source)
      tree = parsed.value
      constants = []
      collect_event_constants(tree, constants)
      constants
    end

    def collect_event_constants(node, constants)
      if event_constant?(node)
        constants << DomainEvent.const_get(node.name)
      end

      children = node.compact_child_nodes
      children.each { |child| collect_event_constants(child, constants) }
    end

    def event_constant?(node)
      if node.is_a?(Prism::ConstantPathNode) == false
        return false
      end

      parent = node.parent
      if parent.nil?
        return false
      end

      constant_name = node.name.to_s
      parent.slice == "DomainEvent" && constant_name.start_with?("EVENT_")
    end

    def projection_classes
      pattern = Rails.root.join("app/projections", "**", "*.rb")
      paths = Dir.glob(pattern)
      paths.sort.map { |path| projection_class_for(path) }
    end

    def projection_class_for(path)
      projections_root = Rails.root.join("app/projections")
      pathname = Pathname.new(path)
      relative = pathname.relative_path_from(projections_root)
      constant_path = relative.to_s.delete_suffix(".rb").camelize
      constant_path.constantize
    end
end
