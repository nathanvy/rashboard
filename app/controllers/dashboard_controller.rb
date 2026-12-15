class DashboardController < ApplicationController
  def index
    @trading_date = trading_date
    return render plain: "Invalid date. Use YYYY-MM-DD.", status: :bad_request unless @trading_date

    Trade.verify_schema!
    day = @trading_date.beginning_of_day...@trading_date.next_day.beginning_of_day
    result = Dashboard::TradeMatcher.call(Trade.where(dtg: day), zone: Time.zone)
    @trades = result[:executions]
    @matching_issues = result[:issues]

    completed = result[:matches].map do |match|
      match.merge(Dashboard::PnlAttribution.call(match))
    end

    @equity_series = Dashboard::IntradayCurve.call(completed, zone: Time.zone)
    @completed = completed.sort_by { |trade| trade[:strike] || BigDecimal("Infinity") }
    buckets = Dashboard::ReturnHistogram.call(@completed)
    @return_histogram = helpers.format_return_histogram(buckets)

    @completed_column_labels = DashboardHelper::COMPLETED_COLUMN_LABELS
    @completed_columns = @completed_column_labels.keys
  rescue Trade::IncompatibleSchema => error
    render plain: error.message, status: :service_unavailable
  end

  private

  def trading_date
    value = params[:date]
    return Date.current if value.nil?
    return unless value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/)

    date = Date.iso8601(value)
    date if date.year.positive?
  rescue Date::Error
    nil
  end
end
