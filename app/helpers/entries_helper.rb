module EntriesHelper
  def show_entry_errors?(entry)
    entry.errors.present?
  end
end
