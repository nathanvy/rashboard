class DashboardController < ApplicationController
  def index
    Trade.verify_schema!
    result = Dashboard::TradeMatcher.call(Trade.all.to_a, zone: Time.zone)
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
end
