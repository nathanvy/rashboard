class Trade < ApplicationRecord
  self.record_timestamps = false

  # The external table may use quoted "Ref", unquoted ref, or omit it on older installations.
  def ref
    read_attribute("Ref") || read_attribute("ref")
  end
end
