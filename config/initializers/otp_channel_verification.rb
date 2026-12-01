Rails.application.config.to_prepare do
  channel_verification = Module.new do
    def verify?(otp:, user: nil, email: nil)
      verified = super
      mark_channel_verified_for(user, email) if verified
      verified
    end

    private

    def mark_channel_verified_for(user, email)
      owner = user || Catalyst.config.user_class.find_by(email: email)
      return unless owner

      request = owner.otp_requests.verified.order(:verified_at).last
      owner.mark_channel_verified(request.delivery_channel) if request
    end
  end

  Catalyst::OtpRequest.singleton_class.prepend(channel_verification)
end
