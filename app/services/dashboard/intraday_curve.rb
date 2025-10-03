module Dashboard
  class IntradayCurve
    def self.call(completed, zone:)
      return [] if completed.empty?

      ordered = completed.sort_by { |trade| trade[:close_dtg] }
      date = ordered.first[:close_dtg].in_time_zone(zone).to_date
      session_start = zone.local(date.year, date.month, date.day, 9, 30)
      cumulative = 0.0
      points = [ [ session_start.to_i * 1_000, cumulative ] ]

      # The opening point anchors the series. All supplied closes contribute, even across dates.
      ordered.each do |trade|
        cumulative += trade[:dPnL].to_f
        points << [ trade[:close_dtg].to_i * 1_000, cumulative ]
      end

      points
    end
  end
end
