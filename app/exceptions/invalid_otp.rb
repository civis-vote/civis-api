class InvalidOtp < BadRequest
  def initialize
    super('Invalid or expired OTP')
  end
end
