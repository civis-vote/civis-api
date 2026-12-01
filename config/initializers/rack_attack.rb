Rack::Attack.throttled_responder = lambda do |_req|
  [
    429,
    { 'Content-Type' => 'application/json' },
    [{ error: 'Rate limit exceeded. Please try again later.' }.to_json]
  ]
end

module ResendVerificationThrottle
  def self.payload(req)
    return unless req.post? && req.path == "/graphql"

    parsed = begin
      body = req.body.read
      req.body.rewind
      JSON.parse(body)
    rescue JSON::ParserError
      nil
    end
    parsed if parsed.is_a?(Hash) && parsed["query"].to_s.include?("authResendVerificationEmail")
  end

  def self.email(req)
    data = payload(req)
    return unless data

    variables = data["variables"]
    variables = begin
      JSON.parse(variables)
    rescue JSON::ParserError, TypeError
      variables
    end if variables.is_a?(String)
    variables["email"] if variables.is_a?(Hash)
  end
end

Rack::Attack.throttle("auth_resend_verification_email/email", limit: 3, period: 1.hour) do |req|
  ResendVerificationThrottle.email(req)
end

Rack::Attack.throttle("auth_resend_verification_email/ip", limit: 10, period: 1.hour) do |req|
  req.ip if ResendVerificationThrottle.payload(req)
end
