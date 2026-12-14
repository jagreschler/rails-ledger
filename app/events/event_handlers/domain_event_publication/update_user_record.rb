module EventHandlers
  module DomainEventPublication
    class UpdateUserRecord
      def self.call(domain_event)
        projection = UserProjection.new
        projection.apply(domain_event)
      end
    end
  end
end
