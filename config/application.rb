require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_view/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module Tallyleaf
  class Application < Rails::Application
    config.load_defaults 8.0
    config.autoload_lib(ignore: %w[assets tasks])

    config.time_zone = "UTC"
    config.active_job.queue_adapter = :solid_queue
    config.action_mailer.default_url_options = { host: "app.tallyleaf.example", protocol: "https" }
  end
end
