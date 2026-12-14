class InvalidEmail < InvalidContact
  def initialize
    super('email address')
  end
end
