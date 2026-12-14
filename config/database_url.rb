require "uri"

module Rashboard
  module DatabaseUrl
    # Rails merges URL parameters over the YAML settings, including database_tasks.
    # Allow connection options without letting the URL reconfigure Rails.
    OPTIONS = %w[host port username pool connect_timeout sslmode sslrootcert sslcert sslkey application_name].freeze

    def self.validate!
      if ENV.key?("PRIMARY_DATABASE_URL")
        raise "Unset PRIMARY_DATABASE_URL. Rashboard uses DATABASE_URL only."
      end

      url = ENV["DATABASE_URL"]
      return if url.nil?

      # Use the same parser as Active Record's ConnectionUrlResolver.
      uri = URI::RFC2396_Parser.new.parse(url)
      unless %w[postgres postgresql].include?(uri.scheme) && uri.path&.match?(%r{\A/[^/]+\z}) && !uri.fragment
        raise "DATABASE_URL must be a PostgreSQL URL with an explicit database name."
      end

      keys = URI.decode_www_form(uri.query.to_s).map(&:first)
      if (keys - OPTIONS).any? || keys.uniq != keys ||
          (uri.host && keys.include?("host")) || (uri.port && keys.include?("port")) ||
          (uri.user && keys.include?("username"))
        raise "DATABASE_URL contains conflicting or unsupported options. See README.md."
      end
    rescue URI::Error, ArgumentError
      raise "Invalid PostgreSQL DATABASE_URL. Check the URL encoding.", cause: nil
    end
  end
end
