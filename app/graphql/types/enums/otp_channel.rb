module Types
  module Enums
    class OtpChannel < Types::BaseEnum
      graphql_name 'OtpChannelEnum'

      value :email
      value :phone
    end
  end
end
