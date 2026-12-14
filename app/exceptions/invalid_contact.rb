class InvalidContact < BadRequest
  def initialize(contact)
    super("Enter a valid #{contact}")
  end
end
