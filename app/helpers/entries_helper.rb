module EntriesHelper
  def show_entry_errors?(entry)
    entry.errors.present?
  end

  def show_reverse_button?(entry)
    entry.reversal_of_id.blank? && entry.reversal_initiated_at.blank?
  end

  def show_reversed_mark?(entry)
    entry.reversal_initiated_at.present?
  end
end
