module RuboCop
  module Cop
    module Ledger
      class NoChainedCall < Base
        MSG = "Assign %<constructor>s to a named local variable before calling %<method>s"

        def on_send(node)
          flag_chained_constructor(node)
        end

        def on_csend(node)
          flag_chained_constructor(node)
        end

        private
          def flag_chained_constructor(node)
            constructor = constructor_call(node)
            return if constructor.nil?
            return if command_call?(constructor, node)

            constructor_text = constructor.source.gsub(/\s+/, " ")
            message = format(
              MSG,
              constructor: constructor_text,
              method: ".#{node.method_name}"
            )
            add_offense(node, message: message)
          end

          def constructor_call(node)
            receiver = node.receiver
            return if receiver.nil?
            return if receiver.call_type? == false
            owner = receiver.receiver
            return if owner.nil?
            return if owner.const_type? == false
            return if factory?(receiver) == false

            receiver
          end

          def factory?(node)
            if node.method?(:new)
              true
            else
              node.method_name.to_s.start_with?("for_")
            end
          end

          def command_call?(constructor, node)
            constructor.method?(:new) && node.method?(:call)
          end
      end
    end
  end
end
