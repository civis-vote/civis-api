module Auth
  module User
    extend ActiveSupport::Concern

    # The Following is required for access_token creation
    def generate_token(type: 'access')
      api_tokens.create!(token_type: type, name: "#{type.to_s.humanize} token").token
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
      %w[admin moderator organisation_employee super_admin].include?(normalized_ct_role_name)
    end

    def role?(role_name)
      normalized_ct_role_name == role_name
    end

    private

    def normalized_ct_role_name
      role_name = ct_role&.name
      return '' if role_name.blank?

      role_name.parameterize.underscore
    end
  end
end
