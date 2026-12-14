require 'rails_helper'

RSpec.describe Mutations::CurrentUser::ContactChangeRequest, type: :graphql do
  let(:query) do
    <<~GQL
      mutation ContactChangeRequest($channel: OtpChannelEnum!, $value: String!) {
        currentUserContactChangeRequest(channel: $channel, value: $value)
      }
    GQL
  end

  let(:user) do
    User.create!(email: Faker::Internet.unique.email, phone_number: "+9198#{8.times.map { rand(10) }.join}", role: :citizen)
  end
  let(:context) { { current_user: user } }
  let(:result) { CivisApiSchema.execute(query, variables: variables, context: context) }

  describe 'email channel' do
    let(:variables) { { channel: 'email', value: 'pending.email@example.com' } }

    it 'creates a request bound to the pending address' do
      expect(result['errors']).to be_nil
      expect(result.dig('data', 'currentUserContactChangeRequest')).to be true

      request = user.otp_requests.active.last
      expect(request.delivery_channel).to eq('email')
      expect(request.email).to eq('pending.email@example.com')
    end

    context 'when the address is owned by another user' do
      let(:variables) { { channel: 'email', value: 'taken.email@example.com' } }

      before { User.create!(email: 'taken.email@example.com', role: :citizen) }

      it 'returns a friendly taken error without creating a request' do
        expect(result.dig('data', 'currentUserContactChangeRequest')).to be_nil
        expect(result['errors'].first['message']).to eq(EmailTaken.new.message)
        expect(user.otp_requests).to be_empty
      end
    end

    context 'when the address is the current address' do
      let(:variables) { { channel: 'email', value: user.email } }

      it 'allows re-requesting the otp' do
        expect(result['errors']).to be_nil
        expect(user.otp_requests.active.last.email).to eq(user.email)
      end
    end
  end

  describe 'phone_number channel' do
    let(:variables) { { channel: 'phone_number', value: '+919876501234' } }

    it 'creates a request bound to the pending number as sent' do
      expect(result['errors']).to be_nil
      expect(result.dig('data', 'currentUserContactChangeRequest')).to be true

      request = user.otp_requests.active.last
      expect(request.delivery_channel).to eq('phone')
      expect(request.phone_number).to eq('+919876501234')
    end

    context 'when the number is owned by another user' do
      let(:variables) { { channel: 'phone_number', value: '+919876501234' } }

      before { User.create!(phone_number: '+919876501234', role: :citizen) }

      it 'returns a friendly taken error without creating a request' do
        expect(result.dig('data', 'currentUserContactChangeRequest')).to be_nil
        expect(result['errors'].first['message']).to eq(PhoneNumberTaken.new.message)
        expect(user.otp_requests).to be_empty
      end
    end

    context 'when the resend limit is reached' do
      let(:variables) { { channel: 'phone_number', value: '+919811112222' } }

      before { 5.times { Catalyst::OtpRequest.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone) } }

      it 'returns the resend limit error' do
        expect(result.dig('data', 'currentUserContactChangeRequest')).to be_nil
        expect(result['errors'].first['message']).to match(/resend limit/i)
      end
    end
  end

  describe 'when unauthenticated' do
    let(:context) { {} }
    let(:variables) { { channel: 'email', value: 'pending.email@example.com' } }

    it 'returns an authorization error' do
      expect(result.dig('data', 'currentUserContactChangeRequest')).to be_nil
      expect(result['errors']).not_to be_empty
    end
  end
end
