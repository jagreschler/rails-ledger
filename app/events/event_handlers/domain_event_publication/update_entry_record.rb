module EventHandlers
  module DomainEventPublication
    class UpdateEntryRecord
      def self.call(domain_event)
        EntryProjection.new.apply(domain_event)
      end
    end
  end
end
