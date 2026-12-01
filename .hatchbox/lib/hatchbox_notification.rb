# frozen_string_literal: true

# Hatchbox deployment notification script
# Sends Slack notifications for deployment lifecycle events.
#
# Usage: HATCHBOX_EVENT_TYPE=<event_type> ruby hatchbox_notification.rb
# event_type: "pre_build", "post_deploy", or "failed_deploy"

require "json"
require "net/http"
require "uri"

require_relative "config"
require_relative "event_types"

module Hatchbox
  module Notification
    def self.run(event_type)
      return unless Config.deployment_alerts?

      payload = EventTypes.build_payload(event_type)
      EventTypes.send_notification(payload)
    rescue => e
      warn "Hatchbox notification failed: #{e.class}: #{e.message}"
      post_error_to_slack("#{e.class}: #{e.message}")
    end

    def self.post_error_to_slack(message)
      webhook = Config.slack_webhook
      return false if webhook.to_s.empty?

      uri = URI.parse(webhook)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true if uri.scheme == "https"
      http.open_timeout = 5
      http.read_timeout = 10

      request = Net::HTTP::Post.new(uri.path, "Content-Type" => "application/json")
      request.body = JSON.generate(text: message)
      response = http.request(request)
      response.code.to_i.between?(200, 299)
    rescue
      false
    end
  end
end

Hatchbox::Notification.run(ENV.fetch("HATCHBOX_EVENT_TYPE", ""))
