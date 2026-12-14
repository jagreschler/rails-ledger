require "test_helper"
require "fileutils"

class GeneratorStubScanTest < ActiveSupport::TestCase
  test "an empty helper and a hello controller are generator stubs" do
    Dir.mktmpdir do |root|
      write_file(root, "app/helpers/home_helper.rb", "module HomeHelper\nend\n")
      write_file(root, "app/helpers/pages_helper.rb", "module PagesHelper\n  # unused\nend\n")
      write_file(root, "app/javascript/controllers/hello_controller.js", "export default class {}\n")
      write_file(root, "app/javascript/controllers/nested/hello_welcome_controller.js", "export default class {}\n")

      scan = GeneratorStubScan.new(root: root)
      messages = scan.messages

      assert_equal [
        "Delete the Rails generator stub app/helpers/home_helper.rb",
        "Delete the Rails generator stub app/helpers/pages_helper.rb",
        "Delete the Rails generator stub app/javascript/controllers/hello_controller.js",
        "Delete the Rails generator stub app/javascript/controllers/nested/hello_welcome_controller.js"
      ], messages
    end
  end

  test "a helper with a method and a named controller stay" do
    Dir.mktmpdir do |root|
      helper = <<~RUBY
        module AccountsHelper
          def show_list?
            true
          end
        end
      RUBY
      write_file(root, "app/helpers/accounts_helper.rb", helper)
      write_file(root, "app/javascript/controllers/application.js", "export {}\n")

      scan = GeneratorStubScan.new(root: root)
      messages = scan.messages

      assert_equal [], messages
    end
  end

  test "the application has no generator stubs" do
    scan = GeneratorStubScan.new(root: Rails.root)
    messages = scan.messages

    assert_equal [], messages
  end

  private
    def write_file(root, relative, contents)
      path = File.join(root, relative)
      directory = File.dirname(path)
      FileUtils.mkdir_p(directory)
      File.write(path, contents)
    end
end
