class ReplicaRecord < ApplicationRecord
  self.abstract_class = true

  connects_to database: { writing: :replica }
end
