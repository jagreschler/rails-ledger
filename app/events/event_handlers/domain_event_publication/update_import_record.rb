module EventHandlers
  module DomainEventPublication
    class UpdateImportRecord
      def self.call(domain_event)
        projection = ImportProjection.new
        projection.apply(domain_event)
      end
    end
  end
end
