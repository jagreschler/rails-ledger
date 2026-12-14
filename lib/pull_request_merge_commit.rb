class PullRequestMergeCommit
  SQUASH_SUBJECT = /\(#(\d+)\)\s*\z/
  MERGE_SUBJECT = /\AMerge pull request #(\d+)\b/

  def initialize(subject:)
    @subject = subject
  end

  def find_number
    subject_text = @subject.to_s
    squash_match = SQUASH_SUBJECT.match(subject_text)
    merge_match = MERGE_SUBJECT.match(subject_text)
    if squash_match.nil?
      chosen_match = merge_match
    else
      chosen_match = squash_match
    end
    if chosen_match.nil?
      nil
    else
      digits = chosen_match[1]
      digits.to_i
    end
  end
end
