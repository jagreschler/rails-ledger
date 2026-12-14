module EventHandlers
  module DomainEventPublication
    class UpdateEntryRecord
      def self.call(domain_event)
        projection = EntryProjection.new
        projection.apply(domain_event)
      end
    end
  end
end
