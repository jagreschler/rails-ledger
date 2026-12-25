module ImportsHelper
  def import_notice(created_count)
    if created_count == 0
      "No new entries."
    else
      added_entries = pluralize(created_count, "entry")
      verb = "were"
      if created_count == 1
        verb = "was"
      end
      "#{added_entries} #{verb} added."
    end
  end

  def show_import_problems?(problems)
    problems.present?
  end
end
