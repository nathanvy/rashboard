module Dashboard
  class TradeMatcher
    # IV is stored as a fraction. Vega uses changes in percentage points.
    IV_TO_PERCENTAGE_POINTS = 100

    class << self
      def call(executions, zone: Time.zone)
        ordered = executions.map { |execution| [ execution, classify(execution) ] }
        ordered.sort_by! { |execution, action| execution_order(execution, action) }
        positions = ordered.group_by do |execution, _|
          [ execution.dtg&.in_time_zone(zone)&.to_date, execution.posid ]
        end

        # Check the entire position before realizing P&L. A restart can reuse an ID.
        by_close = {}
        issues = []
        positions.each_value do |legs|
          case legs
          in [ [ _, :open ] ]
            next
          in [ [ entry, :open ], [ exit_trade, :close ] ] if consistent?(entry, exit_trade)
            by_close[exit_trade.id] = match(entry, exit_trade)
          in [ [ exit_trade, :close ] ]
            issues << { execution_id: exit_trade.id, reason: :unmatched_close }
          else
            legs.each do |execution, action|
              reason = %i[open close].include?(action) ? :invalid_position : action
              issues << { execution_id: execution.id, reason: reason }
            end
          end
        end

        trades = ordered.map(&:first)
        { executions: trades, matches: trades.filter_map { |trade| by_close[trade.id] }, issues: issues }
      end

      private

      def execution_order(execution, action)
        time = execution.dtg
        # Keep undated rows last, as in PostgreSQL's ascending timestamp order.
        [ time.nil? ? 1 : 0, time, action == :open ? 0 : 1, reference_order(execution.ref), execution.id ]
      end

      def reference_order(value)
        reference = value.to_s.strip
        return [ 1 ] if reference.empty?

        # MOCK-2 precedes MOCK-10. Both legs can share a reference and timestamp.
        prefix, number = reference.partition(/\d+\z/)
        [ 0, prefix, number.to_i, reference ]
      end

      def classify(execution)
        return :invalid_posid unless execution.posid.is_a?(Integer) && execution.posid >= 0
        return :missing_time unless execution.dtg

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

      def consistent?(entry, exit_trade)
        entry.qty == exit_trade.qty && entry.symbol == exit_trade.symbol &&
          entry.strike == exit_trade.strike && entry.expiry&.to_date == exit_trade.expiry&.to_date
      end

      def match(entry, exit_trade)
        {
          open_id: entry.id, close_id: exit_trade.id,
          position_id: entry.posid, option_right: (exit_trade.option_right if exit_trade.respond_to?(:option_right)),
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
