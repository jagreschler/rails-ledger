Rails.application.config.to_prepare do
  event_files = Dir.glob(Rails.root.join("app/events/*.rb"))

  event_files.sort.each do |event_file|
    event_name = File.basename(event_file, ".rb").camelize
    event_name.constantize.subscribe
  end
end
