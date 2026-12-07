module Mutations
  module Auth
    class VerifyOtp < Mutations::BaseMutation
      type Types::Objects::ApiKey, null: false

      argument :auth, Types::Inputs::Auth::VerifyOtp, required: true

      def resolve(auth:)
        user = ::User.find_for_login(email: auth[:email], phone_number: auth[:phone_number])
        raise FailedLogin, "You have entered a wrong OTP" unless user.present? && Catalyst::OtpRequest.verify?(user:, otp: auth[:otp])

        user.update(last_active_at: Time.current) if user.last_active_at&.to_date != Date.today
        user.find_or_generate_api_key
        user.live_api_key
      end
    end
  end
end
