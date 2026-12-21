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

  def initialize(root:, baseline: BASELINE)
    @root = root.to_s
    @baseline = baseline
  end

  def messages
    found = file_messages
    stale = stale_baseline_messages
    combined = found + stale
    combined.sort
  end

  private
    def file_messages
      paths = scanned_paths
      paths.filter_map { |path| message_for(path) }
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

    def message_for(path)
      relative = relative_path(path)
      line_count = line_count_for(path)
      baseline_count = @baseline[relative]
      if baseline_count.nil?
        new_file_message(relative, line_count)
      else
        baseline_file_message(relative, line_count, baseline_count)
      end
    end

    def new_file_message(relative, line_count)
      if line_count > MAX_LINES
        "Split #{relative} under #{MAX_LINES} lines (now #{line_count})"
      end
    end

    def baseline_file_message(relative, line_count, baseline_count)
      if line_count > baseline_count
        "#{relative} grew from #{baseline_count} to #{line_count} lines; grandfathered files must not grow"
      elsif line_count <= MAX_LINES
        "Remove #{relative} from BASELINE; it is now #{line_count} lines"
      end
    end

    def stale_baseline_messages
      @baseline.keys.filter_map { |relative| missing_baseline_message(relative) }
    end

    def missing_baseline_message(relative)
      path = File.join(@root, relative)
      if File.file?(path) == false
        "Remove #{relative} from BASELINE; the file is missing"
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
