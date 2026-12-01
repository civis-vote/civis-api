Rails.application.config.to_prepare do
  channel_verification = Module.new do
    def verify?(otp:, user: nil, email: nil)
      verified = super
      if verified
        owner = user || Catalyst.config.user_class.find_by(email: email)
        channel = owner&.otp_requests&.verified&.order(:verified_at)&.last&.delivery_channel
        owner&.mark_channel_verified(channel) if channel
      end
      verified
    end
  end

  Catalyst::OtpRequest.singleton_class.prepend(channel_verification)
end
