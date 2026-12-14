class ContactTaken < BadRequest
  MESSAGE_TEMPLATE = 'This %<contact>s is already registered with another account. Please use a different %<alternative>s'.freeze

  def initialize(contact, alternative)
    super(format(MESSAGE_TEMPLATE, contact:, alternative:))
  end
end
