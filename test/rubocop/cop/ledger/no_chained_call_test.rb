require "test_helper"
require "rubocop"
require_relative "../../../../lib/rubocop/cop/ledger/no_chained_call"

class NoChainedCallTest < ActiveSupport::TestCase
  test "constructor and factory chains need a named local" do
    read_offenses = offenses_for("AccountBalanceCache.new(self).read")
    expire_offenses = offenses_for("AccountBalanceCache.new(entry.account).expire")
    checkpoint_offenses = offenses_for("AccountBalanceCheckpoint.for_user(domain_event.user).persist_if_due(domain_event.stream_id)")
    apply_offenses = offenses_for("AccountProjection.new.apply(domain_event)")

    assert_equal [ "Assign AccountBalanceCache.new(self) to a named local variable before calling .read" ], messages(read_offenses)
    assert_equal [ "Assign AccountBalanceCache.new(entry.account) to a named local variable before calling .expire" ], messages(expire_offenses)
    assert_equal [ "Assign AccountBalanceCheckpoint.for_user(domain_event.user) to a named local variable before calling .persist_if_due" ], messages(checkpoint_offenses)
    assert_equal [ "Assign AccountProjection.new to a named local variable before calling .apply" ], messages(apply_offenses)
  end

  test "a command object may call new then call" do
    offenses = offenses_for("Entries::CreateEntry.new(account: account, description: description, amount: amount).call")

    assert_equal [], messages(offenses)
  end

  test "a named local may receive the next call" do
    source = <<~RUBY
      balance_cache = AccountBalanceCache.new(self)
      balance_cache.read
    RUBY
    offenses = offenses_for(source)

    assert_equal [], messages(offenses)
  end

  test "query chains and framework calls stay" do
    where_offenses = offenses_for("DomainEvent.where(user: user).order(:id)")
    lock_offenses = offenses_for("Entry.lock.find(entry_id)")
    cache_offenses = offenses_for("Rails.cache.fetch(cache_key)")
    mailer_offenses = offenses_for("PasswordsMailer.reset(user).deliver_later")
    basename_offenses = offenses_for("File.basename(event_file, \".rb\").camelize")
    env_offenses = offenses_for("ENV[\"CI\"].present?")

    assert_equal [], messages(where_offenses)
    assert_equal [], messages(lock_offenses)
    assert_equal [], messages(cache_offenses)
    assert_equal [], messages(mailer_offenses)
    assert_equal [], messages(basename_offenses)
    assert_equal [], messages(env_offenses)
  end

  private
    def offenses_for(source)
      config = RuboCop::Config.new(
        { "Ledger/NoChainedCall" => { "Enabled" => true } },
        "/"
      )
      team = RuboCop::Cop::Team.mobilize(
        [ RuboCop::Cop::Ledger::NoChainedCall ],
        config,
        raise_error: true
      )
      processed = RuboCop::ProcessedSource.new(source, 4.0)
      report = team.investigate(processed)
      report.offenses
    end

    def messages(offenses)
      offenses.map(&:message)
    end
end
