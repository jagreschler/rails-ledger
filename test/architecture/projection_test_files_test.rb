require "test_helper"

class ProjectionTestFilesTest < ActiveSupport::TestCase
  test "every projection has its own test file" do
    missing = missing_projection_test_files

    assert_equal [], missing
  end

  private
    def missing_projection_test_files
      projection_paths.filter_map { |path| missing_test_file_message(path) }
    end

    def projection_paths
      pattern = Rails.root.join("app/projections", "**", "*.rb")
      paths = Dir.glob(pattern)
      paths.sort
    end

    def missing_test_file_message(path)
      projections_root = Rails.root.join("app/projections")
      pathname = Pathname.new(path)
      relative = pathname.relative_path_from(projections_root)
      test_relative = relative.to_s.sub(/\.rb\z/, "_test.rb")
      test_path = Rails.root.join("test/projections", test_relative)
      if test_path.exist? == false
        projection_name = relative.to_s.delete_suffix(".rb").camelize
        "#{projection_name} has no test file. Add test/projections/#{test_relative}."
      end
    end
end
