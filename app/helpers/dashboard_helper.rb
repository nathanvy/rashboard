module DashboardHelper
  MATCHING_ISSUES = {
    invalid_posid: "Missing or invalid position ID. Expected a nonnegative integer.",
    missing_time: "Missing execution time. The Eastern trading date is unknown.",
    invalid_side: "Missing or unrecognized side. Expected Buy or Sell.",
    invalid_effect: "Missing or unrecognized effect. Expected Open, To Open, ToOpen, Close, To Close or ToClose.",
    invalid_quantity: "Quantity must be a positive contract count.",
    short_entry: "Sell to open is unsupported for a long-only strategy.",
    short_close: "Buy to close is unsupported for a long-only strategy.",
    unmatched_close: "No entry for this position ID on the same Eastern trading date.",
    invalid_position: "Expected one buy to open followed by one sell to close for the same contract and quantity on this Eastern trading date."
  }.freeze

  TRANSACTION_COLUMN_LABELS = {
    id: "Execution",
    dtg: "Executed (ET)",
    posid: "Position ID",
    symbol: "Symbol",
    conid: "Contract ID",
    side: "Side",
    effect: "Effect",
    qty: "Qty",
    price: "Price ($/share)",
    option_right: "Right",
    strike: "Strike",
    expiry: "Expiry",
    trigger_event: "Trigger",
    from_state: "From state",
    to_state: "To state",
    order_id: "Order ID",
    ref: "Reference",
    spot: "Spot",
    bid: "Bid ($/share)",
    ask: "Ask ($/share)",
    delta: "Delta",
    gamma: "Gamma",
    theta: "Theta",
    vega: "Vega",
    iv: "IV (fraction)"
  }.freeze

  COMPLETED_COLUMN_LABELS = {
    open_id: "Entry",
    close_id: "Exit",
    dPnL: "Realized P&L ($)",
    symbol: "Symbol",
    position_id: "Position ID",
    close_dtg: "Closed (ET)",
    option_right: "Right",
    strike: "Strike",
    expiry: "Expiry",
    qty: "Qty",
    open_price: "Entry ($/contract)",
    close_price: "Exit ($/contract)",
    deltaPL: "Δ P&L ($)",
    thetaPL: "Θ P&L ($)",
    vegaPL: "V P&L ($)",
    gammaPL: "Γ P&L ($)",
    residual: "Residual ($)"
  }.freeze

  def matching_issue_message(reason)
    MATCHING_ISSUES.fetch(reason)
  end

  def transaction_column_labels(execution)
    TRANSACTION_COLUMN_LABELS.select do |column, _|
      execution.has_attribute?(column) || (column == :ref && execution.has_attribute?("Ref"))
    end
  end

  def transaction_value(column, execution)
    value = column == :ref ? execution.ref : execution.read_attribute(column)
    case column
    when :id then "##{value}"
    when :dtg then execution_time(value)
    when :expiry then expiry_date(value)
    else value.presence || "Unavailable"
    end
  end

  def completed_trade_value(column, value)
    return "Unavailable" if value.nil?

    case column
    when :open_id, :close_id
      label = COMPLETED_COLUMN_LABELS.fetch(column)
      link_to "##{value}", "#transaction-#{value}", aria: { label: "#{label} ##{value}" }
    when :close_dtg
      execution_time(value)
    when :expiry
      expiry_date(value)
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

  private

  def execution_time(value)
    return "Unavailable" unless value

    eastern = value.in_time_zone
    tag.time(eastern.strftime("%Y-%m-%d %H:%M:%S.%6N"), datetime: eastern.iso8601(6))
  end

  def expiry_date(value)
    value ? value.to_date.iso8601 : "Unavailable"
  end
end
