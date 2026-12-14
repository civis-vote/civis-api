module Mutations
  module CurrentUser
    class VerifyContactChange < Mutations::BaseMutation
      type Types::Objects::User::CurrentUser, null: false

      argument :channel, Types::Enums::OtpChannel, required: true
      argument :value, String,
               required: true,
               description: "#{CONTACT_VALUE_DESCRIPTION} Must exactly match the value sent to currentUserContactChangeRequest."
      argument :otp, String, required: true

      def resolve(channel:, value:, otp:)
        ::ContactChangeRequest.new(context[:current_user], channel, value).verify!(otp)
      end

      def self.authorized?(_, context)
        context[:current_user].present?
      end
    end
  end
end
