class VersionBump
  def initialize(current_version:, candidate_version:)
    @current_version = current_version
    @candidate_version = candidate_version
  end

  def higher?
    current = Gem::Version.new(normalized_version(@current_version))
    candidate = Gem::Version.new(normalized_version(@candidate_version))
    candidate > current
  end

  private
    def normalized_version(version)
      text = version.to_s
      stripped = text.strip
      if stripped == ""
        "0.0.0"
      else
        stripped
      end
    end
end
