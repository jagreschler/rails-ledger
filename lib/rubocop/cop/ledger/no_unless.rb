module RuboCop
  module Cop
    module Ledger
      class NoUnless < Base
        MSG = "Use if ... == false or a positive if condition instead of unless"

        def on_if(node)
          return if node.unless? == false

          add_offense(node)
        end
      end
    end
  end
end
