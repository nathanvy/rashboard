module Dashboard
  class TradeMatcher
    # IV is stored as a fraction. Vega uses changes in percentage points.
    IV_TO_PERCENTAGE_POINTS = 100

    class << self
      def call(executions)
        opens = {}
        matches = []
        issues = []

        executions.each do |execution|
          action = classify(execution)
          case action
          when :open
            (opens[contract_key(execution)] ||= []) << execution
          when :close
            entry = opens[contract_key(execution)]&.shift
            if entry
              matches << match(entry, execution)
            else
              issues << { execution_id: execution.id, reason: :unmatched_close }
            end
          else
            issues << { execution_id: execution.id, reason: action }
          end
        end

        { matches: matches, issues: issues }
      end

      private

      def classify(execution)
        side = execution.side.to_s.strip.downcase
        effect = execution.effect.to_s.strip.downcase
        return :invalid_side unless %w[buy sell].include?(side)
        return :invalid_quantity unless execution.qty&.positive?

        case effect
        when "open", "toopen"
          side == "buy" ? :open : :short_entry
        when "close", "toclose"
          side == "sell" ? :close : :short_close
        else
          :invalid_effect
        end
      end

      def contract_key(execution)
        right = execution.symbol.include?("Call") ? "CALL" : "PUT"
        [ execution.symbol, execution.strike, execution.expiry.to_s, execution.qty, right ].join("|")
      end

      def match(entry, exit_trade)
        {
          open_id: entry.id, close_id: exit_trade.id,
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
