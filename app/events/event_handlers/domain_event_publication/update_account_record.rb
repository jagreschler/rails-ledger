module EventHandlers
  module DomainEventPublication
    class UpdateAccountRecord
      def self.call(domain_event)
        AccountProjection.new.apply(domain_event)
      end
    end
  end
end
