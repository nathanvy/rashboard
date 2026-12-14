require_relative "boot"

# require "rails/all"
require "rails"                     # core
require "active_model/railtie"      # validations, serializers
require "active_record/railtie"     # ORM
require "active_job/railtie"        # background jobs
require "action_controller/railtie" # controllers, routing
require "action_mailer/railtie"     # mailers
require "action_view/railtie"       # view rendering
require "rails/test_unit/railtie"
require_relative "database_url"

# Validate before Active Record or Rake can parse a URL into a connection.
Rashboard::DatabaseUrl.validate!

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Rashboard
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.0

    # Use the tracked, environment-only configuration even in checkouts that
    # still have an old, ignored config/database.yml.
    config.paths["config/database"] = "config/database.yml.example"
    config.active_record.maintain_test_schema = false
    config.active_record.dump_schema_after_migration = false

    # Asset compilation and listing Rake tasks do not need a database.
    ActiveSupport.on_load(:active_record) do
      raise "Set DATABASE_URL to the read-only PostgreSQL source." if ENV["DATABASE_URL"].blank?
    end

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])
    config.time_zone = "Eastern Time (US & Canada)"
    config.active_record.default_timezone = :utc
    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
