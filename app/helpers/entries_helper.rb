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

  def choose_entry_amount_class(entry)
    if show_reversed_mark?(entry)
      "line-through"
    end
  end

  def show_collapsed_pair?(group)
    group.length == 2
  end

  def entry_date_label(entry)
    occurred_on = entry.occurred_on
    if occurred_on.present?
      occurred_on.strftime("%b %-d, %Y")
    else
      recorded_at = entry.created_at
      l(recorded_at, format: :entry)
    end
  end

  def choose_entry_group_stripe(group_index)
    stripe_count = ENTRY_GROUP_STRIPE_CLASSES.length
    stripe_index = group_index % stripe_count
    ENTRY_GROUP_STRIPE_CLASSES[stripe_index]
  end
end
