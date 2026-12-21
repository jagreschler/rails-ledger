require "test_helper"
require "fileutils"

class FileSizeScanTest < ActiveSupport::TestCase
  test "files at the limit stay" do
    Dir.mktmpdir do |root|
      write_lines(root, "app/models/account.rb", 150)
      write_lines(root, "lib/file_size_scan.rb", 20)
      write_lines(root, "test/models/account_test.rb", 10)

      scan = FileSizeScan.new(root: root, baseline: {})
      messages = scan.messages

      assert_equal [], messages
    end
  end

  test "a new file over 150 lines must be split" do
    Dir.mktmpdir do |root|
      write_lines(root, "app/models/account.rb", 151)

      scan = FileSizeScan.new(root: root, baseline: {})
      messages = scan.messages

      assert_equal [ "Split app/models/account.rb under 150 lines (now 151)" ], messages
    end
  end

  test "a baselined file must not grow" do
    Dir.mktmpdir do |root|
      write_lines(root, "test/integration/accounts_test.rb", 161)
      baseline = { "test/integration/accounts_test.rb" => 160 }

      scan = FileSizeScan.new(root: root, baseline: baseline)
      messages = scan.messages

      assert_equal [ "test/integration/accounts_test.rb grew from 160 to 161 lines; grandfathered files must not grow" ], messages
    end
  end

  test "a baselined file at or under 150 lines must leave the baseline" do
    Dir.mktmpdir do |root|
      write_lines(root, "test/integration/accounts_test.rb", 150)
      baseline = { "test/integration/accounts_test.rb" => 160 }

      scan = FileSizeScan.new(root: root, baseline: baseline)
      messages = scan.messages

      assert_equal [ "Remove test/integration/accounts_test.rb from BASELINE; it is now 150 lines" ], messages
    end
  end

  test "a missing baselined file must leave the baseline" do
    Dir.mktmpdir do |root|
      baseline = { "test/integration/accounts_test.rb" => 160 }

      scan = FileSizeScan.new(root: root, baseline: baseline)
      messages = scan.messages

      assert_equal [ "Remove test/integration/accounts_test.rb from BASELINE; the file is missing" ], messages
    end
  end

  test "the application stays within the file size baseline" do
    scan = FileSizeScan.new(root: Rails.root)
    messages = scan.messages

    assert_equal [], messages
  end

  private
    def write_lines(root, relative, count)
      contents = "line\n" * count
      write_file(root, relative, contents)
    end

    def write_file(root, relative, contents)
      path = File.join(root, relative)
      directory = File.dirname(path)
      FileUtils.mkdir_p(directory)
      File.write(path, contents)
    end
end
