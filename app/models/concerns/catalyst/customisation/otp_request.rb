module Catalyst
  module Customisation::OtpRequest
    extend ActiveSupport::Concern

    included do
      class << self
        def generate!(user: nil, email: nil, phone_number: nil, delivery_channel: nil)
          delivery_channel = (delivery_channel || delivery_channel_for(email || phone_number)).to_sym
          user ||= Catalyst.config.user_class.find_by(email: email) if email.present?

          attributes = { delivery_channel: delivery_channel }
          attributes[:user_id] = user.id if user
          attributes[:email] = email if email.present?
          attributes[:phone_number] = phone_number if phone_number.present?

          transaction do
            scope = where(cancellation_conditions(user:, email:, phone_number:, delivery_channel:))
            scope.timed_out.update_all(status: :time_out, expired_at: DateTime.now)
            scope.active.update_all(status: :cancelled, expired_at: DateTime.now)

            create!(otp: rand(100_000..999_999), status: :created, **attributes)
          end
        end

        def verify?(otp:, user: nil, email: nil, phone_number: nil)
          return false if otp.blank?
          return false if user.blank? && email.blank? && phone_number.blank?

          user ||= Catalyst.config.user_class.find_by(email: email) if email.present?
          otp_requests = where(lookup_conditions(user:, email:, phone_number:))
          otp_requests.timed_out.update_all(status: :time_out, expired_at: DateTime.now)

          active_otp = otp_requests.active.find_by(otp: otp.to_s)
          return false unless active_otp

          verified = otp_requests.active.where(id: active_otp.id, status: :created)
                                 .update_all(status: :verified, verified_at: DateTime.now)
          return false unless verified == 1

          otp_requests.active.where.not(id: active_otp.id)
                      .where(delivery_channel: active_otp.delivery_channel)
                      .update_all(status: :cancelled, expired_at: DateTime.now)
          active_otp.reload.after_verified
          true
        end

        private

        def cancellation_conditions(user:, email:, phone_number:, delivery_channel:)
          if user
            { user_id: user.id, delivery_channel: delivery_channel }
          elsif phone_number.present?
            { user_id: nil, delivery_channel: delivery_channel, phone_number: phone_number }
          else
            { user_id: nil, delivery_channel: delivery_channel, email: email }
          end
        end

        def lookup_conditions(user:, email:, phone_number:)
          conditions = {}
          conditions[:user_id] = user.id if user
          if phone_number.present?
            conditions[:delivery_channel] = :phone
            conditions[:phone_number] = phone_number
          elsif email.present?
            conditions[:delivery_channel] = :email
            conditions[:email] = email
          end
          conditions
        end
      end

      private

      def deliver_via_phone
        phone_provider = resolve_delivery_provider(Catalyst.config.otp_delivery_provider)
        if phone_provider.nil?
          Rails.logger.error("Catalyst: otp_delivery_channel is #{Catalyst.config.otp_delivery_channel} but no otp_delivery_provider configured.")
          return
        end

        phone_provider.deliver(user:, otp:, template: :otp, phone_number: phone_number.presence)
      rescue StandardError => e
        Rails.logger.error("Catalyst: OTP phone delivery failed: #{e.message}")
      end

      def validate_otp_sent_recently
        condition = if phone_number.present?
                      { phone_number: phone_number }
                    elsif email.present?
                      { email: email }
                    elsif user.present?
                      { user_id: user.id }
                    else
                      errors.add(:base, "User, email or phone number is required")
                      return errors
                    end

        otp_requests = Catalyst::OtpRequest.where(condition).where("created_at >= ?", 30.seconds.ago)
        return if otp_requests.count < 5

        errors.add(:base, "You've reached the resend limit. Please wait 30 seconds before trying again.")
      end

      def matches_owner_contact?(owner)
        return email.blank? || owner.email.to_s.casecmp?(email.to_s) if delivery_channel == 'email'

        phone_number.blank? || owner.phone_number == phone_number
      end
    end

    def after_verified
      owner = user || Catalyst.config.user_class.find_by(email: email)
      return if owner.blank? || !matches_owner_contact?(owner)

      owner.mark_channel_verified(delivery_channel)
    end
  end
end
