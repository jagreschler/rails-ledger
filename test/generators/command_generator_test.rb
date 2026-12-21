require "test_helper"
require "rails/generators/test_case"
require Rails.root.join("lib/generators/command/command_generator")

class CommandGeneratorTest < Rails::Generators::TestCase
  tests CommandGenerator
  destination Rails.root.join("tmp/generators/command_generator")

  setup do
    test_name = name
    unique = "command_generator_#{Process.pid}_#{test_name}"
    destination_path = Rails.root.join("tmp/generators", unique)
    self.class.destination destination_path
    prepare_destination
  end

  test "generates a namespaced command with keyword arguments" do
    run_generator [ "accounts/archive_account", "account", "reason" ]

    assert_file "app/commands/accounts/archive_account.rb", <<~RUBY
      class Accounts::ArchiveAccount
        def self.call(account:, reason:)
          new(account: account, reason: reason).call
        end

        def initialize(account:, reason:)
          @account = account
          @reason = reason
        end

        def call
        end
      end
    RUBY

    assert_file "test/commands/accounts/archive_account_test.rb", <<~RUBY
      require "test_helper"

      class Accounts::ArchiveAccountTest < ActiveSupport::TestCase
      end
    RUBY

    assert_generated_command_is_clean("app/commands/accounts/archive_account.rb", "Accounts::ArchiveAccount", [ :account, :reason ])
    assert_generated_files_pass_rubocop(
      "app/commands/accounts/archive_account.rb",
      "test/commands/accounts/archive_account_test.rb"
    )
  end

  test "generates a command with no arguments" do
    run_generator [ "ping" ]

    assert_file "app/commands/ping.rb", <<~RUBY
      class Ping
        def self.call
          new.call
        end

        def call
        end
      end
    RUBY

    assert_file "test/commands/ping_test.rb", <<~RUBY
      require "test_helper"

      class PingTest < ActiveSupport::TestCase
      end
    RUBY

    assert_generated_command_is_clean("app/commands/ping.rb", "Ping", [])
    assert_generated_files_pass_rubocop("app/commands/ping.rb", "test/commands/ping_test.rb")
  end

  private
    def assert_generated_command_is_clean(relative_path, class_name, keyword_names)
      absolute_path = File.join(destination_root, relative_path)
      source = File.read(absolute_path)
      assert_equal false, source.include?("TODO")
      assert_equal false, source.match?(/^\s*#/)

      load absolute_path
      command_class = class_name.constantize
      class_call = command_class.method(:call)
      instance_call = command_class.instance_method(:call)
      initialize_method = command_class.instance_method(:initialize)

      assert_equal keyword_parameters(keyword_names), class_call.parameters
      assert_equal [], instance_call.parameters
      assert_equal keyword_parameters(keyword_names), initialize_method.parameters
    end

    def keyword_parameters(keyword_names)
      keyword_names.map { |keyword_name| [ :keyreq, keyword_name ] }
    end

    def assert_generated_files_pass_rubocop(*relative_paths)
      absolute_paths = relative_paths.map { |relative_path| File.join(destination_root, relative_path) }
      rubocop_path = Rails.root.join("bin/rubocop")
      rubocop = rubocop_path.to_s
      command = [ rubocop, *absolute_paths ]
      output = IO.popen(command, err: [ :child, :out ], &:read)
      status = $?

      assert status.success?, output
    end
end
