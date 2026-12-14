module Mutations
  module CurrentUser
    class ContactChangeRequest < Mutations::BaseMutation
      type Boolean, null: false

      argument :channel, Types::Enums::OtpChannel, required: true
      argument :value, String, required: true, description: CONTACT_VALUE_DESCRIPTION

      def resolve(channel:, value:)
        ::ContactChangeRequest.new(context[:current_user], channel, value).request!
        true
      end

      def self.authorized?(_, context)
        context[:current_user].present?
      end
    end
  end
end
