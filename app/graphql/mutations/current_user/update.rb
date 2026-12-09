module Mutations
  module CurrentUser
    class Update < Mutations::BaseMutation
      PHONE_NUMBER_TAKEN_MESSAGE = 'This phone number is already registered with another account. Please use a different number'.freeze

      type Types::Objects::User::CurrentUser, null: false

      argument :user, Types::Inputs::CurrentUser::Update, required: true

      def resolve(user:)
        current_user = context[:current_user]
        user_input = user.to_h
        profile_picture = user_input.delete(:profile_picture_file)

        # TODO: Enforce email AND phone_number presence on profile completion once
        # user import finishes and clients have collected phone numbers for a while.
        # Until then, phone is optional here and completeness is enforced in the UI.
        begin
          ActiveRecord::Base.transaction do
            current_user.update! user_input
          end
        rescue ActiveRecord::RecordInvalid => e
          phone_number_taken = Array(e.record.errors.details[:phone_number]).any? { |error| error[:error] == :taken }
          raise BadRequest, PHONE_NUMBER_TAKEN_MESSAGE if phone_number_taken

          raise
        rescue ActiveRecord::RecordNotUnique => e
          raise BadRequest, PHONE_NUMBER_TAKEN_MESSAGE if e.message.include?('index_users_on_phone_number')

          raise
        end

        current_user.save_attachment_with_base64(:profile_picture, profile_picture[:content], profile_picture[:filename]) if profile_picture.present?
        current_user
      end

      def self.authorized?(_, context)
        context[:current_user].present?
      end
    end
  end
end
