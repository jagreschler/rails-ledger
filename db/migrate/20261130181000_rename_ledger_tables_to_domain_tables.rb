class RenameLedgerTablesToDomainTables < ActiveRecord::Migration[8.1]
  def change
    rename_table :ledger_events, :domain_events
    rename_table :ledger_snapshots, :domain_snapshots
    rename_index :domain_events,
      "index_ledger_events_on_user_and_stream_sequence",
      "index_domain_events_on_user_and_stream_sequence"
    rename_index :domain_snapshots,
      "index_ledger_snapshots_on_user_and_stream_sequence",
      "index_domain_snapshots_on_user_and_stream_sequence"
  end
end
