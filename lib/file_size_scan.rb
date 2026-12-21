class FileSizeScan
  MAX_LINES = 150
  BASELINE = {
    "test/commands/fake_data/generate_fake_data_test.rb" => 157,
    "test/commands/replication/replay_new_events_test.rb" => 187,
    "test/controllers/api/domain_events_controller_test.rb" => 197,
    "test/integration/accounts_test.rb" => 337,
    "test/integration/reverse_entry_test.rb" => 314
  }.freeze
  ROOTS = %w[app lib test].freeze
  EXTENSIONS = %w[.rb .erb .js .css].freeze
  Result = Struct.new(:errors, :warnings, keyword_init: true)

  def initialize(root:, baseline: BASELINE)
    @root = root.to_s
    @baseline = baseline
  end

  def result
    errors = []
    warnings = []
    collect_file_findings(errors, warnings)
    collect_missing_baseline_warnings(warnings)
    Result.new(errors: errors.sort, warnings: warnings.sort)
  end

  private
    def collect_file_findings(errors, warnings)
      paths = scanned_paths
      paths.each { |path| record_path(path, errors, warnings) }
    end

    def scanned_paths
      ROOTS.flat_map { |folder| paths_in(folder) }.sort
    end

    def paths_in(folder)
      pattern = File.join(@root, folder, "**", "*")
      found = Dir.glob(pattern)
      found.select { |path| scanned_file?(path) }
    end

    def scanned_file?(path)
      if File.file?(path) == false
        return false
      end

      EXTENSIONS.include?(File.extname(path))
    end

    def record_path(path, errors, warnings)
      relative = relative_path(path)
      line_count = line_count_for(path)
      baseline_count = @baseline[relative]
      if baseline_count.nil?
        warning = oversized_warning(relative, line_count)
        if warning.nil? == false
          warnings << warning
        end
      else
        record_baseline_file(relative, line_count, baseline_count, errors, warnings)
      end
    end

    def oversized_warning(relative, line_count)
      if line_count <= MAX_LINES
        return
      end

      if relative.start_with?("test/")
        "Split #{relative} into topic-based categories (now #{line_count} lines)"
      else
        "#{relative} is getting unwieldy (now #{line_count} lines)"
      end
    end

    def record_baseline_file(relative, line_count, baseline_count, errors, warnings)
      if line_count > baseline_count
        errors << "#{relative} grew from #{baseline_count} to #{line_count} lines; grandfathered files must not grow"
      elsif line_count <= MAX_LINES
        warnings << "Remove #{relative} from BASELINE; it is now #{line_count} lines"
      end
    end

    def collect_missing_baseline_warnings(warnings)
      @baseline.each_key do |relative|
        path = File.join(@root, relative)
        if File.file?(path) == false
          warnings << "Remove #{relative} from BASELINE; the file is missing"
        end
      end
    end

    def line_count_for(path)
      File.foreach(path).count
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
