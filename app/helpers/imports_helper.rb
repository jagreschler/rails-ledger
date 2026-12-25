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

  def show_empty_imports_message?(imports)
    imports.blank?
  end

  def show_import_history?(imports)
    imports.present?
  end

  def import_time_label(import_row)
    imported_at = import_row.imported_at
    l(imported_at, format: :import)
  end
end
