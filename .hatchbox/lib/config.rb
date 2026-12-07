# frozen_string_literal: true

require "uri"

module Hatchbox
  module Config
    def self.app_name
      ENV.fetch("APP_NAME", nil)
    end

    def self.hatchbox_app_id
      ENV.fetch("HATCHBOX_APP_ID", nil)
    end

    def self.hatchbox_logs_url
      "https://app.hatchbox.io/apps/#{hatchbox_app_id}/logs/#{ENV.fetch("LOG_ID", "")}"
    end

    def self.app_url
      url = ENV.fetch("APP_URL", nil)
      return if url.to_s.empty?

      url = url.match?(%r{\Ahttps?://}i) ? url : "https://#{url}"
      unless valid_url?(url)
        raise "APP_URL is not configured properly: #{url.inspect} (expected something like https://myapp-staging.com)"
      end

      url
    end

    def self.valid_url?(url)
      uri = URI.parse(url)
      uri.is_a?(URI::HTTP) && uri.host
    rescue URI::InvalidURIError
      false
    end
    private_class_method :valid_url?

    def self.slack_webhook
      ENV.fetch("SLACK_WEBHOOK_URL", nil)
    end

    def self.deployment_alerts?
      ENV.fetch("DEPLOYMENT_ALERTS", "true") != "false"
    end
  end
end
