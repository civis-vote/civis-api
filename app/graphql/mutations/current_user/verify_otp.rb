module Mutations
  module CurrentUser
    class VerifyOtp < Mutations::BaseMutation
      include ChannelHelpers

      INVALID_OTP_MESSAGE = 'Invalid or expired OTP'.freeze

      type Types::Objects::User::CurrentUser, null: false

      argument :channel, Types::Enums::OtpChannel, required: true
      argument :value, String, required: true
      argument :otp, String, required: true

      def resolve(channel:, value:, otp:)
        current_user = context[:current_user]
        attribute = channel_attribute(channel)
        normalized = normalize_channel_value(channel, value)
        raise BadRequest, invalid_value_message(channel) if normalized.blank?

        begin
          ActiveRecord::Base.transaction do
            verify_pending_value!(current_user, attribute, normalized, otp)
            current_user.update!(attribute => normalized)
            current_user.mark_channel_verified(channel)
          end
        rescue ActiveRecord::RecordInvalid => e
          raise BadRequest, taken_message(channel) if taken_error?(e.record.errors, attribute)

          raise
        rescue ActiveRecord::RecordNotUnique => e
          raise BadRequest, taken_message(channel) if e.message.include?(unique_index(channel))

          raise
        end

        current_user
      end

      def self.authorized?(_, context)
        context[:current_user].present?
      end

      private

      def verify_pending_value!(current_user, attribute, normalized, otp)
        verified = Catalyst::OtpRequest.verify?(**{ user: current_user, otp: otp, attribute => normalized })
        raise BadRequest, INVALID_OTP_MESSAGE unless verified
      end

      def taken_error?(errors, attribute)
        errors.details[attribute].any? { |detail| detail[:error] == :taken }
      end

      def unique_index(channel)
        channel.to_sym == :phone ? 'index_users_on_phone_number' : 'index_users_on_email'
      end
    end
  end
end
