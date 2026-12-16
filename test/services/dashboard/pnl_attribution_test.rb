require "minitest/autorun"
require "bigdecimal"
require_relative "../../../app/services/dashboard"
require_relative "../../../app/services/dashboard/pnl_attribution"

class PnlAttributionTest < Minitest::Test
  def test_profitable_trade
    match = {
      qty: 2,
      open_price: BigDecimal("100.00"),
      close_price: BigDecimal("125.00")
    }
    result = Dashboard::PnlAttribution.call(match)
    assert_equal BigDecimal("50.00"), result[:dPnL]
  end

  def test_losing_trade
    match = {
      qty: 2,
      open_price: BigDecimal("100.00"),
      close_price: BigDecimal("75.00")
    }

    result = Dashboard::PnlAttribution.call(match)
    assert_equal BigDecimal("-50.00"), result[:dPnL]
  end

  def test_breakeven_trade
    match = {
      qty: 2,
      open_price: BigDecimal("100.00"),
      close_price: BigDecimal("100.00")
    }

    result = Dashboard::PnlAttribution.call(match)
    assert_equal BigDecimal("0.00"), result[:dPnL]
  end

  def test_worthless_atexit
    match = {
      qty: 2,
      open_price: BigDecimal("100.00"),
      close_price: BigDecimal("0.00")
    }

    result = Dashboard::PnlAttribution.call(match)
    assert_equal BigDecimal("0.00"), result[:dPnL]
  end

  def test_missing_exit_price
    match = {
      qty: 2,
      open_price: BigDecimal("100.00"),
      close_price: nil
    }
    result = Dashboard::PnlAttribution.call(match)
    assert_equal nil, result[:dPnL]
  end

  def test_delta_and_gamma
    match = {
      qty: 1,
      open_spot: BigDecimal("100.00"),
      close_spot: BigDecimal("102.00"),
      open_delta: BigDecimal("0.50"),
      open_gamma: BigDecimal("0.05")
    }
    result = Dashboard::PnlAttribution.call(match)

    assert_equal BigDecimal("100"), result[:deltaPL]
    assert_equal BigDecimal("10"), result[:gammaPL]
  end

  def test_delta_and_gamma_when_spot_falls
  match = {
    qty: 1,
    open_spot: BigDecimal("100"),
    close_spot: BigDecimal("98"),
    open_delta: BigDecimal("0.50"),
    open_gamma: BigDecimal("0.05")
  }

  result = Dashboard::PnlAttribution.call(match)

  assert_equal BigDecimal("-100"), result[:deltaPL]
  assert_equal BigDecimal("10"), result[:gammaPL]
end
end

