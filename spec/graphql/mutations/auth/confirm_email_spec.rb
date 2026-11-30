require 'rails_helper'

RSpec.describe Mutations::Auth::ConfirmEmail, type: :graphql do
  let(:user) do
    User.create!(first_name: 'Confirm', last_name: 'User', email: 'confirm.me@example.com',
                 password: 'Password@123', role: :citizen).tap do |user|
      user.update_column(:confirmation_token, 'real-token')
    end
  end

  let(:query) do
    <<~GQL
      mutation ConfirmEmail($confirmationToken: String!) {
        authConfirmEmail(confirmationToken: $confirmationToken) { accessToken expiresAt }
      }
    GQL
  end

  let(:variables) { { confirmationToken: user.confirmation_token } }
  let(:result) { gql_execute(query, variables: variables, context: {}) }

  before do
    mailer = double(deliver_now: true)
    allow(UserMailer).to receive(:verification_email).and_return(mailer)
  end

  it 'confirms the user and issues an access token' do
    expect(result['errors']).to be_nil
    expect(result.dig('data', 'authConfirmEmail', 'accessToken')).to be_present
    expect(user.reload.confirmed_at).to be_present
    expect(user.reload.confirmation_token).to be_nil
  end

  describe 'with an unknown token' do
    let(:variables) { { confirmationToken: 'not-a-real-token' } }

    it 'rejects the confirmation' do
      expect(result.dig('data', 'authConfirmEmail')).to be_nil
      expect(result['errors'].first['message']).to eq('User is not authorized to perform this action')
    end
  end
end
