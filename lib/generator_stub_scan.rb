require "prism"

class GeneratorStubScan
  DELETE_MESSAGE = "Delete the Rails generator stub"
  HELPER_GLOB = "app/helpers/**/*_helper.rb"
  CONTROLLER_GLOB = "app/javascript/controllers/**/hello_*.js"

  def initialize(root:)
    @root = root.to_s
  end

  def messages
    paths = stub_paths
    lines = []
    paths.each do |path|
      lines << delete_message(path)
    end
    lines
  end

  private
    def stub_paths
      helpers = helper_paths
      controllers = controller_paths
      combined = helpers + controllers
      combined.sort
    end

    def helper_paths
      pattern = File.join(@root, HELPER_GLOB)
      found = Dir.glob(pattern)
      stubs = []
      found.each do |path|
        if empty_helper?(path)
          stubs << path
        end
      end
      stubs
    end

    def controller_paths
      pattern = File.join(@root, CONTROLLER_GLOB)
      Dir.glob(pattern)
    end

    def empty_helper?(path)
      source = File.read(path)
      parsed = Prism.parse(source)
      success = parsed.success?
      if success
        tree = parsed.value
        statements = tree.statements
        nodes = statements.body
        empty_modules?(nodes)
      else
        false
      end
    end

    def empty_modules?(nodes)
      if nodes.empty?
        return false
      end

      nodes.each do |node|
        if empty_module?(node) == false
          return false
        end
      end
      true
    end

    def empty_module?(node)
      if node.type != :module_node
        return false
      end

      body = node.body
      if body.nil?
        return true
      end

      inner_nodes = body.body
      inner_nodes.empty?
    end

    def delete_message(path)
      relative = relative_path(path)
      "#{DELETE_MESSAGE} #{relative}"
    end

    def relative_path(path)
      prefix = "#{@root}/"
      if path.start_with?(prefix)
        path.delete_prefix(prefix)
      else
        path
      end
    end
end
