class Replication::VerifyReplication
  USER_FIELDS = %w[email_address password_digest stream_id].freeze
  ACCOUNT_FIELDS = %w[name user_id stream_id closed_at].freeze
  ENTRY_FIELDS = %w[description amount_cents account_id stream_id reversal_of_stream_id reversal_initiated_at occurred_on import_stream_id].freeze
  IMPORT_FIELDS = %w[account_id stream_id filename created_entries_count imported_at].freeze

  def self.call
    new.call
  end

  def call
    mismatches = []
    mismatches.concat(missing_or_changed_on_replica(User, ReplicaUser, "User", USER_FIELDS))
    mismatches.concat(extra_on_replica(User, ReplicaUser, "User"))
    mismatches.concat(missing_or_changed_on_replica(Account, ReplicaAccount, "Account", ACCOUNT_FIELDS))
    mismatches.concat(extra_on_replica(Account, ReplicaAccount, "Account"))
    mismatches.concat(missing_or_changed_on_replica(Entry, ReplicaEntry, "Entry", ENTRY_FIELDS))
    mismatches.concat(extra_on_replica(Entry, ReplicaEntry, "Entry"))
    mismatches.concat(missing_or_changed_on_replica(Import, ReplicaImport, "Import", IMPORT_FIELDS))
    mismatches.concat(extra_on_replica(Import, ReplicaImport, "Import"))
    mismatches
  end

  private
    def missing_or_changed_on_replica(primary_model, replica_model, label, fields)
      mismatches = []
      primary_model.find_each do |primary_record|
        replica_record = replica_model.find_by(id: primary_record.id)
        if replica_record.nil?
          mismatches << "#{label} #{primary_record.id} is missing on the replica"
        else
          field_lines = field_mismatches(label, primary_record, replica_record, fields)
          mismatches.concat(field_lines)
        end
      end
      mismatches
    end

    def extra_on_replica(primary_model, replica_model, label)
      mismatches = []
      replica_model.find_each do |replica_record|
        primary_record = primary_model.find_by(id: replica_record.id)
        if primary_record.nil?
          mismatches << "Replica #{label} #{replica_record.id} is not on the primary"
        end
      end
      mismatches
    end

    def field_mismatches(label, primary_record, replica_record, fields)
      mismatches = []
      fields.each do |field_name|
        primary_value = primary_record.public_send(field_name)
        replica_value = replica_record.public_send(field_name)
        if primary_value != replica_value
          mismatch = "#{label} #{primary_record.id} #{field_name}: primary is #{primary_value.inspect}, replica is #{replica_value.inspect}"
          mismatches << mismatch
        end
      end
      mismatches
    end
end
