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

    it 'rejects the request' do
      expect(result.dig('data', 'authResendVerificationEmail')).to be_nil
      expect(result['errors'].first['message']).to eq('Email not found')
    end
  end
end
