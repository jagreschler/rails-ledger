class RunningEntryBalances
  def initialize(entry_groups)
    @entry_groups = entry_groups
  end

  def compute
    oldest_first = @entry_groups.reverse
    running_cents = 0
    balances_oldest_first = []

    oldest_first.each do |group|
      running_cents = add_group(running_cents, group)
      balances_oldest_first << running_cents
    end

    balances_oldest_first.reverse
  end

  private
    def add_group(running_cents, group)
      group.each do |entry|
        running_cents = running_cents + entry.amount_cents
      end
      running_cents
    end
end
