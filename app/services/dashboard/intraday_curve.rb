module Dashboard
  class IntradayCurve
    def self.call(completed, zone:)
      dated = completed.select { |trade| trade[:close_dtg] && trade[:dPnL] }
      ordered = dated.sort_by { |trade| trade[:close_dtg] }
      sessions = ordered.group_by { |trade| trade[:close_dtg].in_time_zone(zone).to_date }

      sessions.map do |date, trades|
        market_open = zone.local(date.year, date.month, date.day, 9, 30)
        start = [ market_open, trades.first[:close_dtg] ].min
        cumulative = BigDecimal("0")
        points = [ [ epoch_ms(start), cumulative ] ]

        trades.each do |trade|
          cumulative += trade.fetch(:dPnL)
          points << [ epoch_ms(trade[:close_dtg]), cumulative ]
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
