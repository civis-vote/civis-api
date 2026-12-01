require 'rails_helper'

RSpec.describe Mutations::Auth::ResendVerificationEmail, type: :graphql do
  let(:user) do
    User.create!(first_name: 'Test', last_name: 'User', email: 'resend@example.com',
                 password: 'Password@123', role: :citizen)
  end

  let(:query) do
    <<~GQL
      mutation ResendVerificationEmail($email: String!) {
        authResendVerificationEmail(email: $email)
      }
    GQL
  end

  let(:variables) { { email: user.email } }
  let(:result) { gql_execute(query, variables: variables, context: {}) }

  let(:mailer) { double(deliver_now: true) }

  before do
    allow(UserMailer).to receive(:verification_email).and_return(mailer)
  end

  it 'generates a fresh confirmation token and emails the verification link' do
    expect(result.dig('data', 'authResendVerificationEmail')).to be(true)

    token = user.reload.confirmation_token
    expect(token).to be_present
    expect(UserMailer).to have_received(:verification_email).with(user, user.confirmation_url)
    expect(user.confirmation_url).to include("token=#{token}")
  end

  describe 'with an unknown email' do
    let(:variables) { { email: 'nobody@example.com' } }

    it 'returns true and sends nothing, revealing no account existence' do
      expect(result['errors']).to be_nil
      expect(result.dig('data', 'authResendVerificationEmail')).to be(true)
      expect(UserMailer).not_to have_received(:verification_email)
    end
  end

  describe 'with an already confirmed user' do
    before { user.update_column(:confirmed_at, Time.current) }

    it 'returns true but sends no fresh login link' do
      expect(result.dig('data', 'authResendVerificationEmail')).to be(true)
      expect(UserMailer).not_to have_received(:verification_email)
      expect(user.reload.confirmation_token).to be_nil
    end
  end

  it 'stamps confirmation_sent_at so the token expires' do
    result
    expect(user.reload.confirmation_sent_at).to be_within(5.seconds).of(Time.current)
  end
end
