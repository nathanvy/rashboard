module DashboardHelper
  MATCHING_ISSUES = {
    invalid_side: "Missing or unrecognized side. Expected Buy or Sell.",
    invalid_effect: "Missing or unrecognized effect. Expected Open, To Open, ToOpen, Close, To Close or ToClose.",
    invalid_quantity: "Quantity must be a positive contract count.",
    short_entry: "Sell to open is unsupported for a long-only strategy.",
    short_close: "Buy to close is unsupported for a long-only strategy.",
    unmatched_close: "No open buy matches this contract and quantity."
  }.freeze

  COMPLETED_COLUMN_LABELS = {
    symbol: "Symbol",
    close_dtg: "Closed (ET)",
    dPnL: "Total P&L",
    strike: "Strike",
    qty: "Qty",
    open_price: "Entry Px",
    close_price: "Exit Px",
    deltaPL: "Δ P&L",
    thetaPL: "Θ P&L",
    vegaPL: "V P&L",
    gammaPL: "Γ P&L",
    residual: "Residual"
  }.freeze

  def matching_issue_message(reason)
    MATCHING_ISSUES.fetch(reason)
  end

  def completed_trade_value(column, value)
    return "Unavailable" if value.nil?

    case column
    when :close_dtg
      time_tag(value.in_time_zone, format: "%Y-%m-%d %H:%M:%S")
    when :open_price, :close_price, :dPnL, :deltaPL, :thetaPL, :vegaPL, :gammaPL, :residual
      # Action View's number_with_precision first validates the value as a Float.
      ActiveSupport::NumberHelper.number_to_rounded(value, precision: 2, round_mode: :half_up)
    else
      value
    end
  end

  def format_return_histogram(buckets)
    labels = buckets.map do |bucket|
      lower, upper = bucket.values_at(:lower, :upper)
      if lower.infinite?
        "< #{upper.to_s("F")}%"
      elsif upper.infinite?
        "≥ #{lower.to_s("F")}%"
      else
        "#{lower.to_s("F")}% ≤ return < #{upper.to_s("F")}%"
      end
    end

    { labels: labels, counts: buckets.pluck(:count) }
  end
end
