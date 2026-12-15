module Dashboard
  class IntradayCurve
    def self.call(completed, zone:)
      dated = completed.select { |trade| trade[:close_dtg] && trade[:dPnL] }
      # Preserve the matcher's execution order for simultaneous closes.
      ordered = dated.sort_by.with_index { |trade, index| [ trade[:close_dtg], index ] }
      sessions = ordered.group_by { |trade| trade[:close_dtg].in_time_zone(zone).to_date }

      sessions.map do |date, trades|
        market_open = zone.local(date.year, date.month, date.day, 9, 30)
        start = [ market_open, trades.first[:close_dtg] ].min
        cumulative = BigDecimal("0")
        points = [ { x: epoch_ms(start), pnl: cumulative, baseline: true } ]

        trades.each do |trade|
          closed = trade.fetch(:close_dtg).in_time_zone(zone)
          realized = trade.fetch(:dPnL)
          cumulative += realized
          points << {
            x: epoch_ms(closed), close_time: closed.iso8601(6), baseline: false,
            symbol: trade[:symbol], position_id: trade.fetch(:position_id).to_s,
            open_id: trade.fetch(:open_id).to_s, close_id: trade.fetch(:close_id).to_s,
            trade_pnl: realized, pnl: cumulative
          }
        end

        { date: date, points: points }
      end
    end

    def self.epoch_ms(time)
      (time.to_r * 1_000).to_i
    end
    private_class_method :epoch_ms
  end
end
