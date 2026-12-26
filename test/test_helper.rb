ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
    def with_memory_cache
      previous_cache = Rails.cache
      Rails.cache = ActiveSupport::Cache::MemoryStore.new
      yield
    ensure
      Rails.cache = previous_cache
    end

    def reset_primary_rows
      Import.delete_all
      Entry.delete_all
      Account.delete_all
      Session.delete_all
      DomainSnapshot.delete_all
      DomainEvent.delete_all
      User.delete_all
    end
  end
end
