module DashboardHelper
  MATCHING_ISSUES = {
    invalid_side: "Missing or unrecognized side. Expected Buy or Sell.",
    invalid_effect: "Missing or unrecognized effect. Expected Open, ToOpen, Close or ToClose.",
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

  def format_return_histogram(buckets)
    labels = buckets.map do |bucket|
      lower, upper = bucket.values_at(:lower, :upper)
      if lower.infinite?
        format("≤ %.1f%%", upper)
      elsif upper.infinite?
        format("≥ %.1f%%", lower)
      else
        format("%.1f – %.1f%%", lower, upper)
      end
    end

    { labels: labels, counts: buckets.pluck(:count) }
  end
end
