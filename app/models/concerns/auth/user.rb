module Auth
  module User
    extend ActiveSupport::Concern

    # The Following is required for access_token creation
    def generate_token(type: 'access')
      exp = type == 'access' ? (Time.now + 2.hours).to_i : (Time.now + 6.month).to_i
      payload = { user_id: id, iat: Time.now.to_i, exp: }
      secret_token = Rails.application.credentials.dig(:auth, :"#{type}_token_secret")
      token = JWT.encode(payload, secret_token)
      api_tokens.create!(token:)
      token
    end

    CONFIRMATION_TOKEN_TTL = 24.hours

    def send_email_verification
      return if confirmed_at.present?

      update_columns(confirmation_token: SecureRandom.uuid, confirmation_sent_at: Time.current, updated_at: Time.current)
      UserMailer.verification_email(self, confirmation_url).deliver_now
    end

    def confirmation_token_expired?
      confirmation_sent_at.blank? || confirmation_sent_at < CONFIRMATION_TOKEN_TTL.ago
    end

    def confirm
      update_columns(confirmed_at: Time.current, confirmation_token: nil, updated_at: Time.current)
    end

    def mark_channel_verified(channel)
      column = channel.to_s == 'phone' ? :phone_verified_at : :confirmed_at
      update_columns(column => Time.current, updated_at: Time.current) if self[column].blank?
    end

    def can_access_admin_panel?
      %w[admin moderator organisation_employee super_admin].include?(ct_role&.name&.parameterize&.underscore.to_s)
    end

    def role?(role_name)
      ct_role&.name&.parameterize&.underscore.to_s == role_name
    end
  end
end
