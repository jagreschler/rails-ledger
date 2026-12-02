module EntriesHelper
  ENTRY_GROUP_STRIPE_CLASSES = [ "entry-group-a bg-white", "entry-group-b bg-gray-100" ].freeze

  def show_entry_errors?(entry)
    entry.errors.present?
  end

  def show_reverse_button?(entry)
    entry.reversal_initiated_at.blank?
  end

  def show_reversed_mark?(entry)
    entry.reversal_initiated_at.present?
  end

  def show_collapsed_pair?(group)
    group.length == 2
  end

  def group_entries_for_display(entries)
    ordered_entries = entries.to_a
    groups = []
    index = 0

    while index < ordered_entries.length
      index = append_entry_group(groups, ordered_entries, index)
    end

    groups
  end

  def choose_entry_group_stripe(group_index)
    stripe_count = ENTRY_GROUP_STRIPE_CLASSES.length
    stripe_index = group_index % stripe_count
    ENTRY_GROUP_STRIPE_CLASSES[stripe_index]
  end

  def find_single_entry(group)
    group.first
  end

  def find_reversal_entry(group)
    group.first
  end

  def find_original_entry(group)
    group.last
  end

  private
    def append_entry_group(groups, ordered_entries, index)
      entry = ordered_entries[index]
      following_entry = ordered_entries[index + 1]

      if pair_for_display?(entry, following_entry)
        groups << [ entry, following_entry ]
        next_index = index + 2
      else
        groups << [ entry ]
        next_index = index + 1
      end

      next_index
    end

    def pair_for_display?(entry, following_entry)
      if following_entry.nil?
        return false
      end

      original_stream_id = entry.reversal_of_stream_id
      if original_stream_id.blank?
        return false
      end

      original_stream_id == following_entry.stream_id
    end
end
