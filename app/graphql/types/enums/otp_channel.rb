module Types
  module Enums
    class OtpChannel < Types::BaseEnum
      graphql_name 'OtpChannelEnum'

      value :email
      value :phone_number
    end
  end
end
