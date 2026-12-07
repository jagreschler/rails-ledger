class PullRequestVersion
  def initialize(pull_request_number:, candidate_version:)
    @pull_request_number = pull_request_number
    @candidate_version = candidate_version
  end

  def matches?
    if stripped_number.blank?
      return false
    end

    candidate = stripped_candidate
    expected = expected_version
    candidate == expected
  end

  def expected_version
    "0.#{stripped_number}.0"
  end

  private
    def stripped_number
      number_text = @pull_request_number.to_s
      number_text.strip
    end

    def stripped_candidate
      candidate_text = @candidate_version.to_s
      candidate_text.strip
    end
end
