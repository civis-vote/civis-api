module Mutations
  module CurrentUser
    class RequestOtp < Mutations::BaseMutation
      include ChannelHelpers

      type Boolean, null: false

      argument :channel, Types::Enums::OtpChannel, required: true
      argument :value, String, required: true

      def resolve(channel:, value:)
        current_user = context[:current_user]
        attribute = channel_attribute(channel)
        normalized = normalize_channel_value(channel, value)
        raise BadRequest, invalid_value_message(channel) if normalized.blank?
        raise BadRequest, taken_message(channel) if contact_owned_by_other?(current_user, **{ attribute => normalized })

        generate_otp(current_user, **{ attribute => normalized })

        true
      end

      def self.authorized?(_, context)
        context[:current_user].present?
      end

      private

      def contact_owned_by_other?(current_user, email: nil, phone_number: nil)
        owner = email.present? ? ::User.find_by(email: email) : ::User.find_by(phone_number: phone_number)
        owner.present? && owner.id != current_user.id
      end

      def generate_otp(current_user, attributes)
        otp_request = begin
          Catalyst::OtpRequest.generate!(user: current_user, **attributes)
        rescue ActiveRecord::RecordInvalid => e
          e.record
        end
        raise BadRequest, otp_request.errors.full_messages.to_sentence if otp_request.errors.any?
      end
    end
  end
end
