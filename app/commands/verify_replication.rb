class VerifyReplication
  USER_FIELDS = %w[email_address password_digest stream_id].freeze
  ACCOUNT_FIELDS = %w[name user_id stream_id closed_at].freeze
  ENTRY_FIELDS = %w[description amount_cents account_id stream_id].freeze

  def self.call
    new.call
  end

  def call
    mismatches = []
    user_mismatches = compare_records(User, ReplicaUser, "User", USER_FIELDS)
    account_mismatches = compare_records(Account, ReplicaAccount, "Account", ACCOUNT_FIELDS)
    entry_mismatches = compare_records(Entry, ReplicaEntry, "Entry", ENTRY_FIELDS)
    mismatches.concat(user_mismatches)
    mismatches.concat(account_mismatches)
    mismatches.concat(entry_mismatches)
    mismatches
  end

  private
    def compare_records(primary_model, replica_model, label, fields)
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
