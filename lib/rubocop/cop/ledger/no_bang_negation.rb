module RuboCop
  module Cop
    module Ledger
      class NoBangNegation < Base
        MSG = "Use == false, .nil?, .blank?, or a positive check instead of !"

        def on_send(node)
          prefix_bang = node.prefix_bang?
          return if prefix_bang == false
          return if prefix_bang.nil?

          add_offense(node)
        end
      end
    end
  end
end
