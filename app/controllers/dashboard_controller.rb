class DashboardController < ApplicationController
  def index
    @trades = Trade.order(:dtg).load
    result = Dashboard::TradeMatcher.call(@trades)
    @matching_issues = result[:issues]

    completed = result[:matches].map do |match|
      match.merge(Dashboard::PnlAttribution.call(match))
    end

    @completed = completed.sort_by { |trade| trade[:strike] }
    @equity_series = Dashboard::IntradayCurve.call(@completed, zone: Time.zone)
    buckets = Dashboard::ReturnHistogram.call(@completed)
    @return_histogram = helpers.format_return_histogram(buckets)

    @completed_column_labels = DashboardHelper::COMPLETED_COLUMN_LABELS
    @completed_columns = @completed_column_labels.keys
  end
end
