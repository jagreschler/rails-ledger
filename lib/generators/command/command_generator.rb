class CommandGenerator < Rails::Generators::NamedBase
  source_root File.expand_path("templates", __dir__)

  argument :keywords, type: :array, default: [], banner: "keyword"

  def create_command_file
    template "command.rb.tt", command_file_path
  end

  def create_command_test_file
    template "command_test.rb.tt", command_test_file_path
  end

  private
    def command_file_path
      File.join("app/commands", *class_path, "#{file_name}.rb")
    end

    def command_test_file_path
      File.join("test/commands", *class_path, "#{file_name}_test.rb")
    end

    def keyword_list
      names = keywords
      labeled = names.map { |keyword| "#{keyword}:" }
      labeled.join(", ")
    end

    def keyword_pairs
      names = keywords
      pairs = names.map { |keyword| "#{keyword}: #{keyword}" }
      pairs.join(", ")
    end
end
