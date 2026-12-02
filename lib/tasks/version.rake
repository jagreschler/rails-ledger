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
end
