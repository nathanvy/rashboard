class Trade < ApplicationRecord
  self.primary_key = "id"
  self.record_timestamps = false
  # Legacy expiry timestamps represent calendar dates, even at midnight UTC.
  self.skip_time_zone_conversion_for_attributes = [ :expiry ]

  class IncompatibleSchema < StandardError; end

  REQUIRED_COLUMNS = {
    %i[integer] => %w[id qty posid],
    %i[text string] => %w[symbol side effect],
    %i[timestamptz datetime] => %w[dtg],
    %i[date timestamptz datetime] => %w[expiry],
    %i[decimal] => %w[strike price delta theta gamma vega spot iv]
  }.freeze

  def self.verify_schema!
    raise IncompatibleSchema, "The trading source is missing the trades table." unless table_exists?

    invalid = REQUIRED_COLUMNS.flat_map do |types, names|
      names.reject { |name| types.include?(columns_hash[name]&.type) }
    end
    if invalid.any?
      raise IncompatibleSchema, "Missing or incompatible trades columns: #{invalid.join(", ")}."
    end
  end

  def readonly?
    true
  end

  # The external table may use quoted "Ref", unquoted ref, or omit it on older installations.
  def ref
    read_attribute("Ref") || read_attribute("ref")
  end
end
