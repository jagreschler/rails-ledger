namespace :version do
  desc "Fail when VERSION is not a higher semver than origin/main"
  task check: :environment do
    candidate_path = Rails.root.join("VERSION")
    candidate_file = File.read(candidate_path)
    current_file = `git show origin/main:VERSION 2>/dev/null`
    bump = VersionBump.new(current_version: current_file, candidate_version: candidate_file)
    if bump.higher?
      puts "VERSION is higher than origin/main"
    else
      puts "VERSION must be higher than origin/main"
      exit 1
    end
  end

  desc "Fail when VERSION is not 0.<PULL_REQUEST_NUMBER>.0"
  task check_pull_request: :environment do
    number = ENV["PULL_REQUEST_NUMBER"]
    number_text = number.to_s
    stripped_number = number_text.strip
    if stripped_number.blank?
      puts "PULL_REQUEST_NUMBER is required"
      exit 1
    end

    candidate_path = Rails.root.join("VERSION")
    candidate_file = File.read(candidate_path)
    pr_version = PullRequestVersion.new(pull_request_number: stripped_number, candidate_version: candidate_file)
    expected = pr_version.expected_version
    if pr_version.matches?
      puts "VERSION is #{expected}"
    else
      puts "VERSION must be #{expected}"
      exit 1
    end
  end

  desc "Print the pull request number from SUBJECT"
  task print_pull_request_number: :environment do
    commit = PullRequestMergeCommit.new(subject: ENV["SUBJECT"])
    found = commit.find_number
    if found.present?
      puts found
    end
  end

  desc "Print pre-release notes for the pull request JSON in PR_JSON_FILE"
  task print_prerelease_notes: :environment do
    payload_path = ENV["PR_JSON_FILE"]
    payload_file = File.read(payload_path)
    payload = JSON.parse(payload_file)
    notes = PrereleaseNotes.new(
      body: payload["body"],
      title: payload["title"],
      pull_request_url: payload["url"]
    )
    rendered = notes.render
    puts rendered
  end
end
