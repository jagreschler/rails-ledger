require "test_helper"

class ReplicaIndexesTest < ActiveSupport::TestCase
  REPLICATED_TABLES = %w[users accounts entries imports].freeze

  test "the replica has every index the primary has on a replicated table" do
    missing = missing_replica_indexes

    assert_equal [], missing
  end

  private
    def missing_replica_indexes
      REPLICATED_TABLES.flat_map { |table_name| missing_indexes_for(table_name) }
    end

    def missing_indexes_for(table_name)
      primary_connection = ActiveRecord::Base.connection
      replica_connection = ReplicaRecord.connection
      primary_indexes = indexes_for(primary_connection, table_name)
      replica_indexes = indexes_for(replica_connection, table_name)
      missing_indexes = primary_indexes - replica_indexes
      missing_indexes.map { |index_columns| missing_index_message(table_name, index_columns) }
    end

    def indexes_for(connection, table_name)
      definitions = connection.indexes(table_name)
      definitions.map { |definition| definition.columns }
    end

    def missing_index_message(table_name, index_columns)
      column_list = index_columns.join(", ")
      "Replica #{table_name} is missing index on #{column_list}. Add it with a replica migration in db/replica_migrate and update db/replica_schema.rb."
    end
end
