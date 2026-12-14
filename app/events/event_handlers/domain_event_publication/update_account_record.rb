module EventHandlers
  module DomainEventPublication
    class UpdateAccountRecord
      def self.call(domain_event)
        projection = AccountProjection.new
        projection.apply(domain_event)
      end
    end
  end
end
