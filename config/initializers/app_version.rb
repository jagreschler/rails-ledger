version_path = Rails.root.join("VERSION")
version_file = File.read(version_path)
APP_VERSION = version_file.strip
