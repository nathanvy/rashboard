module Dashboard
  class PnlAttribution
    HALF = BigDecimal("0.5")
    THETA_PRECISION = 36

    class << self
      def call(match)
        qty = match[:qty]
        shares = qty * CONTRACT_MULTIPLIER if qty
        # The matcher supplies prices in dollars per contract and IV in percentage points.
        price_change = change(match[:open_price], match[:close_price])
        spot_change = change(match[:open_spot], match[:close_spot])
        iv_change = change(match[:open_iv], match[:close_iv])

        realized = price_change * qty if price_change && qty
        delta = match[:open_delta] * spot_change * shares if match[:open_delta] && spot_change && shares
        gamma = HALF * match[:open_gamma] * spot_change**2 * shares if match[:open_gamma] && spot_change && shares
        theta = theta_pnl(match, shares)
        vega = match[:open_vega] * iv_change * shares if match[:open_vega] && iv_change && shares
        residual = realized - (delta + gamma + theta + vega) if realized && delta && gamma && theta && vega

        {
          dPnL: realized, deltaPL: delta, thetaPL: theta, vegaPL: vega, gammaPL: gamma,
          residual: residual
        }
      end

      private

      def change(opening, closing)
        closing - opening if opening && closing
      end

      def theta_pnl(match, shares)
        return unless match[:open_theta] && match[:open_dtg] && match[:close_dtg] && shares

        # Subtract exact timestamps before converting to decimal seconds. Time subtraction returns a Float.
        seconds = BigDecimal(match[:close_dtg].to_r - match[:open_dtg].to_r, THETA_PRECISION)
        (match[:open_theta] * seconds * shares).div(86_400, THETA_PRECISION)
      end
    end
  end
end
