module Mutations
  module Auth
    class ResendVerificationEmail < Mutations::BaseMutation
      type Boolean, null: false

      argument :email, String, nil, required: true

      def resolve(email:)
        ::User.find_by(email: email)&.send_email_verification
        true
      end
    end
  end
end
