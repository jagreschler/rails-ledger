module EventHandlers
  module DomainEventPublication
    class UpdateUserRecord
      def self.call(domain_event)
        UserProjection.new.apply(domain_event)
      end
    end
  end
end
