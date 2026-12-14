class ContactChangeRequest
  attr_reader :user, :attribute, :value

  def initialize(user, attribute, value)
    @user = user
    @attribute = attribute.to_sym
    @value = value
  end

  def request!
    validate_value!
    ensure_available!

    Catalyst::OtpRequest.generate!(user:, delivery_channel:, **{ attribute => value })
  end

  def verify!(otp)
    validate_value!

    ActiveRecord::Base.transaction do
      verify_otp!(otp)
      user.update!(attribute => value)
      user.mark_channel_verified(delivery_channel)
    end

    user
  rescue ActiveRecord::RecordInvalid => e
    raise taken_exception if taken_error?(e.record.errors, attribute)

    raise
  rescue ActiveRecord::RecordNotUnique => e
    raise taken_exception if e.message.include?(unique_index)

    raise
  end

  private

  def validate_value!
    raise invalid_value_exception if value.blank?
  end

  def ensure_available!
    owner = User.find_by(attribute => value)
    raise taken_exception if owner.present? && owner.id != user.id
  end

  def verify_otp!(otp)
    verified = Catalyst::OtpRequest.verify?(user:, otp:, **{ attribute => value })
    raise InvalidOtp unless verified
  end

  def delivery_channel
    attribute == :phone_number ? :phone : :email
  end

  def taken_exception
    attribute == :phone_number ? PhoneNumberTaken : EmailTaken
  end

  def invalid_value_exception
    attribute == :phone_number ? InvalidPhoneNumber : InvalidEmail
  end

  def taken_error?(errors, changed_attribute)
    errors.details[changed_attribute].any? { |detail| detail[:error] == :taken }
  end

  def unique_index
    attribute == :phone_number ? 'index_users_on_phone_number' : 'index_users_on_email'
  end
end
