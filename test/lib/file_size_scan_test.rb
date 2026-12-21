require "test_helper"
require "fileutils"

class FileSizeScanTest < ActiveSupport::TestCase
  test "files at the limit stay clean" do
    Dir.mktmpdir do |root|
      write_lines(root, "app/models/account.rb", 150)
      write_lines(root, "lib/file_size_scan.rb", 20)
      write_lines(root, "test/models/account_test.rb", 10)

      scan = FileSizeScan.new(root: root, baseline: {})
      result = scan.result

      assert_equal [], result.errors
      assert_equal [], result.warnings
    end
  end

  test "a long test file warns to split into topic-based categories" do
    Dir.mktmpdir do |root|
      write_lines(root, "test/models/account_test.rb", 151)

      scan = FileSizeScan.new(root: root, baseline: {})
      result = scan.result

      assert_equal [], result.errors
      assert_equal [ "Split test/models/account_test.rb into topic-based categories (now 151 lines)" ], result.warnings
    end
  end

  test "a long app or lib file warns that it is getting unwieldy" do
    Dir.mktmpdir do |root|
      write_lines(root, "app/models/account.rb", 151)
      write_lines(root, "lib/file_size_scan.rb", 151)

      scan = FileSizeScan.new(root: root, baseline: {})
      result = scan.result

      assert_equal [], result.errors
      assert_equal [
        "app/models/account.rb is getting unwieldy (now 151 lines)",
        "lib/file_size_scan.rb is getting unwieldy (now 151 lines)"
      ], result.warnings
    end
  end

  test "a baselined file must not grow" do
    Dir.mktmpdir do |root|
      write_lines(root, "test/integration/accounts_test.rb", 161)
      baseline = { "test/integration/accounts_test.rb" => 160 }

      scan = FileSizeScan.new(root: root, baseline: baseline)
      result = scan.result

      assert_equal [ "test/integration/accounts_test.rb grew from 160 to 161 lines; grandfathered files must not grow" ], result.errors
      assert_equal [], result.warnings
    end
  end

  test "a baselined file at or under 150 lines warns to leave the baseline" do
    Dir.mktmpdir do |root|
      write_lines(root, "test/integration/accounts_test.rb", 150)
      baseline = { "test/integration/accounts_test.rb" => 160 }

      scan = FileSizeScan.new(root: root, baseline: baseline)
      result = scan.result

      assert_equal [], result.errors
      assert_equal [ "Remove test/integration/accounts_test.rb from BASELINE; it is now 150 lines" ], result.warnings
    end
  end

  test "a missing baselined file warns to leave the baseline" do
    Dir.mktmpdir do |root|
      baseline = { "test/integration/accounts_test.rb" => 160 }

      scan = FileSizeScan.new(root: root, baseline: baseline)
      result = scan.result

      assert_equal [], result.errors
      assert_equal [ "Remove test/integration/accounts_test.rb from BASELINE; the file is missing" ], result.warnings
    end
  end

  test "the application has no file size errors" do
    scan = FileSizeScan.new(root: Rails.root)
    result = scan.result

    assert_equal [], result.errors
    assert_equal [], result.warnings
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
