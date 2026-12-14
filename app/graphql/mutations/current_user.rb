module Mutations
  module CurrentUser
    PHONE_NUMBER_TAKEN_MESSAGE = 'This phone number is already registered with another account. Please use a different number'.freeze
    EMAIL_TAKEN_MESSAGE = 'This email is already registered with another account. Please use a different email'.freeze

    module ChannelHelpers
      private

      def channel_attribute(channel)
        channel.to_sym == :phone ? :phone_number : :email
      end

      def normalize_channel_value(channel, value)
        channel.to_sym == :phone ? ::User.normalize_phone(value) : value.to_s.strip.presence
      end

      def invalid_value_message(channel)
        channel.to_sym == :phone ? 'Enter a valid phone number' : 'Enter a valid email address'
      end

      def taken_message(channel)
        channel.to_sym == :phone ? PHONE_NUMBER_TAKEN_MESSAGE : EMAIL_TAKEN_MESSAGE
      end
    end
  end
end
