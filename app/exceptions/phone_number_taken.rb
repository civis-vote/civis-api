class PhoneNumberTaken < ContactTaken
  def initialize
    super('phone number', 'number')
  end
end
