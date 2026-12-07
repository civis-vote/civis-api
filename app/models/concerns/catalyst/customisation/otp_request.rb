module Catalyst
  module Customisation::OtpRequest
    extend ActiveSupport::Concern

    def after_verified
      owner = user || Catalyst.config.user_class.find_by(email: email)
      owner&.mark_channel_verified(delivery_channel)
    end
  end
end
