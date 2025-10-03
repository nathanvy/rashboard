module Dashboard
  class PnlAttribution
    def self.call(match)
      qty = match[:qty]
      # The matcher supplies prices in dollars per contract and IV in percentage points.
      realized = (match[:close_price].to_f - match[:open_price].to_f) * qty.to_f
      spot_change = match[:close_spot].to_f - match[:open_spot].to_f
      iv_change = match[:close_iv].to_f - match[:open_iv].to_f
      elapsed_days = (match[:close_dtg] - match[:open_dtg]) / 1.day.to_f

      delta = match[:open_delta].to_f * spot_change * CONTRACT_MULTIPLIER * qty
      theta = match[:open_theta].to_f * elapsed_days * CONTRACT_MULTIPLIER * qty
      vega = match[:open_vega].to_f * iv_change * CONTRACT_MULTIPLIER * qty
      gamma = 0.5 * match[:open_gamma].to_f * spot_change**2 * CONTRACT_MULTIPLIER * qty

      {
        dPnL: realized, deltaPL: delta, thetaPL: theta, vegaPL: vega, gammaPL: gamma,
        residual: realized - (delta + theta + vega + gamma)
      }
    end
  end
end
