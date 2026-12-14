module Types
  module Inputs
    module CurrentUser
      class Update < Types::BaseInputObject
        graphql_name "CurrentUserUpdateInput"
        CONTACT_FIELD_DEPRECATION_REASON =
          'Use currentUserContactChangeRequest and currentUserVerifyContactChange to change contact fields; ' \
          'unchanged values are ignored (CIV-207)'.freeze

        argument :city_id, Integer, nil, required: false
        argument :designation, String, nil, required: false
        argument :email, String, nil, required: false, deprecation_reason: CONTACT_FIELD_DEPRECATION_REASON
        argument :first_name, String, nil, required: false
        argument :last_name, String, nil, required: false
        argument :organization, String, nil, required: false
        argument :phone_number, String, nil, required: false, deprecation_reason: CONTACT_FIELD_DEPRECATION_REASON
        argument :profile_picture_file, Types::Inputs::Attachment, nil, required: false
        argument :notify_for_new_consultation, Boolean, nil, required: false
        argument :newsletter_subscription, Boolean, nil, required: false
        argument :theme_ids, [Integer], nil, required: false
        argument :area_of_impact_ids, [Integer], nil, required: false
      end
    end
  end
end
