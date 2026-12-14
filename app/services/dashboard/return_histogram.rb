module Dashboard
  class ReturnHistogram
    EDGES = %w[-Infinity -2 -1.5 -1 -0.5 0 0.5 1 1.5 2 Infinity].map { |edge| BigDecimal(edge) }.freeze

    def self.call(completed)
      buckets = EDGES.each_cons(2).map { |lower, upper| { lower: lower, upper: upper, count: 0 } }

      completed.each do |trade|
        entry, close_price = trade.values_at(:open_price, :close_price)
        next unless entry&.positive? && close_price

        # Compare against sorted upper bounds without rounding a quotient near an edge.
        scaled_change = (close_price - entry) * 100
        bucket = buckets.find { |range| scaled_change < range[:upper] * entry }
        bucket[:count] += 1 if bucket
      end

      buckets
    end
  end
end
