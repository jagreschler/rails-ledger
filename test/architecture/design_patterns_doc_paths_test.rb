require "test_helper"

class DesignPatternsDocPathsTest < ActiveSupport::TestCase
  PATH_PREFIXES = %w[
    app/
    bin/
    config/
    db/
    docs/
    lib/
    public/
    script/
    storage/
    test/
    vendor/
  ].freeze
  ROOT_FILES = %w[
    .rubocop.yml
    .ruby-version
    AGENTS.md
    Gemfile
    Gemfile.lock
    README.md
    Rakefile
    VERSION
  ].freeze

  test "every path in docs/design-patterns.md exists" do
    missing = referenced_paths.reject { |path| path_exists?(path) }
    violations = missing.map { |path| missing_path_message(path) }

    assert_equal [], violations
  end

  private
    def referenced_paths
      doc_path = Rails.root.join("docs/design-patterns.md")
      source = File.read(doc_path)
      matches = source.scan(/`([^`]+)`/)
      spans = matches.flatten
      paths = spans.flat_map { |span| paths_in(span) }
      unique_paths = paths.uniq
      unique_paths.sort
    end

    def paths_in(span)
      tokens = span.split
      tokens.filter_map { |token| repo_path(token) }
    end

    def repo_path(token)
      cleaned = token.delete_suffix("/")
      if placeholder?(cleaned)
        return
      end
      if ROOT_FILES.include?(cleaned)
        return cleaned
      end
      if PATH_PREFIXES.any? { |prefix| cleaned.start_with?(prefix) }
        cleaned
      end
    end

    def placeholder?(token)
      token.include?("<") || token.include?(">") || token.include?("*") || token.include?("...")
    end

    def path_exists?(relative_path)
      absolute = Rails.root.join(relative_path)
      file_exists = File.exist?(absolute)
      dir_exists = Dir.exist?(absolute)
      file_exists || dir_exists
    end

    def missing_path_message(path)
      "#{path} is referenced in docs/design-patterns.md but does not exist. Update docs/design-patterns.md or restore the file."
    end
end
