RSpec.configure do |config|
  config.before do
    allow(Rails.application.credentials).to receive(:dig).and_call_original
    allow(Rails.application.credentials).to receive(:dig).with(:auth, :access_token_secret).and_return(SecureRandom.hex(32))
    allow(Rails.application.credentials).to receive(:dig).with(:auth, :refresh_token_secret).and_return(SecureRandom.hex(32))
  end
end
