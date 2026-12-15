module Dashboard
  class TradeMatcher
    # IV is stored as a fraction. Vega uses changes in percentage points.
    IV_TO_PERCENTAGE_POINTS = 100

    class << self
      def call(executions)
        opens = []
        matches = []
        issues = []

        ordered = executions.map { |execution| [ execution, classify(execution) ] }
        ordered.sort_by! { |execution, action| execution_order(execution, action) }

        ordered.each do |execution, action|
          case action
          when :open
            opens << execution
          when :close
            index = opens.find_index { |entry| entry.conid == execution.conid && entry.qty == execution.qty }
            if index
              matches << match(opens.delete_at(index), execution)
            else
              issues << { execution_id: execution.id, reason: :unmatched_close }
            end
          else
            issues << { execution_id: execution.id, reason: action }
          end
        end

        { executions: ordered.map(&:first), matches: matches, issues: issues }
      end

      private

      def execution_order(execution, action)
        time = execution.dtg
        # Keep undated rows last, as in PostgreSQL's ascending timestamp order.
        [ time.nil? ? 1 : 0, time, reference_order(execution.ref, action), execution.id ]
      end

      def reference_order(value, action)
        reference = value.to_s.strip
        return [ 1 ] if reference.empty?

        # MOCK-2 precedes MOCK-10. Both legs can share a reference and timestamp.
        prefix, number = reference.partition(/\d+\z/)
        [ 0, prefix, number.to_i, reference, action == :open ? 0 : 1 ]
      end

      def classify(execution)
        return :invalid_conid unless execution.conid.is_a?(Integer) && execution.conid.positive?

        side = execution.side.to_s.strip.downcase
        effect = execution.effect.to_s.strip.downcase
        return :invalid_side unless %w[buy sell].include?(side)
        return :invalid_quantity unless execution.qty&.positive?

        case effect
        when "open", "toopen", "to open"
          side == "buy" ? :open : :short_entry
        when "close", "toclose", "to close"
          side == "sell" ? :close : :short_close
        else
          :invalid_effect
        end
      end

      def match(entry, exit_trade)
        {
          open_id: entry.id, close_id: exit_trade.id,
          conid: exit_trade.conid, option_right: (exit_trade.option_right if exit_trade.respond_to?(:option_right)),
          symbol: exit_trade.symbol, strike: exit_trade.strike, expiry: exit_trade.expiry, qty: entry.qty,
          open_dtg: entry.dtg, close_dtg: exit_trade.dtg,
          open_price: entry.price&.*(CONTRACT_MULTIPLIER),
          close_price: exit_trade.price&.*(CONTRACT_MULTIPLIER),
          open_spot: entry.spot, close_spot: exit_trade.spot,
          open_iv: entry.iv&.*(IV_TO_PERCENTAGE_POINTS),
          close_iv: exit_trade.iv&.*(IV_TO_PERCENTAGE_POINTS),
          open_delta: entry.delta, close_delta: exit_trade.delta,
          open_theta: entry.theta, close_theta: exit_trade.theta,
          open_vega: entry.vega, close_vega: exit_trade.vega,
          open_gamma: entry.gamma, close_gamma: exit_trade.gamma
        }
      end
    end
  end
end
