class InvalidPhoneNumber < InvalidContact
  def initialize
    super('phone number')
  end
end
