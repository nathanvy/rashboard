module Dashboard
  class ReturnHistogram
    EDGES = [ -Float::INFINITY, -2.0, -1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5, 2.0, Float::INFINITY ].freeze

    def self.call(completed)
      buckets = EDGES.each_cons(2).map { |lower, upper| { lower: lower, upper: upper, count: 0 } }

      completed.each do |trade|
        entry = trade[:open_price]
        percent = (trade[:close_price] - entry) / entry * 100.0
        bucket = buckets.find { |range| percent >= range[:lower] && percent < range[:upper] }
        bucket[:count] += 1 if bucket
      end

      buckets
    end
  end
end
