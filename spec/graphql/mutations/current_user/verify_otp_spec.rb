require 'rails_helper'

RSpec.describe Mutations::CurrentUser::VerifyOtp, type: :graphql do
  let(:query) do
    <<~GQL
      mutation VerifyOtp($channel: OtpChannelEnum!, $value: String!, $otp: String!) {
        currentUserVerifyOtp(channel: $channel, value: $value, otp: $otp) {
          email
          phoneNumber
          isVerified
        }
      }
    GQL
  end

  let(:user) do
    User.create!(email: Faker::Internet.unique.email, phone_number: "+9198#{8.times.map { rand(10) }.join}", role: :citizen)
  end
  let(:context) { { current_user: user } }
  let(:result) { CivisApiSchema.execute(query, variables: variables, context: context) }

  describe 'email channel' do
    let(:pending_email) { 'new.email@example.com' }
    let!(:request) { Catalyst::OtpRequest.generate!(user:, email: pending_email, delivery_channel: :email) }
    let(:variables) { { channel: 'email', value: pending_email, otp: request.otp.to_s } }

    it 'commits the pending address and marks it verified' do
      expect(result['errors']).to be_nil
      expect(user.reload.email).to eq(pending_email)
      expect(user.reload.confirmed_at).to be_present
      expect(request.reload).to be_verified
    end

    it 'sets the verified timestamp after the update clears it' do
      user.update_columns(confirmed_at: Time.current)

      result
      expect(user.reload.confirmed_at).to be_present
    end

    context 'when another user claims the address before verification' do
      before { User.create!(email: pending_email, role: :citizen) }

      it 'returns a friendly taken error and keeps the request active' do
        expect(result['errors'].first['message']).to eq(Mutations::CurrentUser::EMAIL_TAKEN_MESSAGE)
        expect(user.reload.email).not_to eq(pending_email)
        expect(user.otp_requests.active.last).to be_present
      end
    end

    context 'when the database unique constraint is violated' do
      before do
        allow(user).to receive(:update!).and_raise(
          ActiveRecord::RecordNotUnique.new('duplicate key value violates unique constraint "index_users_on_email"')
        )
      end

      it 'returns a friendly taken error' do
        expect(result['errors'].first['message']).to eq(Mutations::CurrentUser::EMAIL_TAKEN_MESSAGE)
      end
    end
  end

  describe 'phone channel' do
    let(:pending_phone) { '+919811112222' }
    let!(:request) { Catalyst::OtpRequest.generate!(user:, phone_number: pending_phone, delivery_channel: :phone) }
    let(:variables) { { channel: 'phone', value: '9811112222', otp: request.otp.to_s } }

    it 'commits the pending number and marks it verified' do
      expect(result['errors']).to be_nil
      expect(user.reload.phone_number).to eq(pending_phone)
      expect(user.reload.phone_verified_at).to be_present
      expect(user.reload.confirmed_at).to be_nil
    end

    context 'when another user claims the number before verification' do
      before { User.create!(phone_number: pending_phone, role: :citizen) }

      it 'returns a friendly taken error and keeps the request active' do
        expect(result['errors'].first['message']).to eq(Mutations::CurrentUser::PHONE_NUMBER_TAKEN_MESSAGE)
        expect(user.reload.phone_number).not_to eq(pending_phone)
        expect(user.otp_requests.active.last).to be_present
      end
    end
  end

  describe 'with a wrong otp' do
    let!(:request) { Catalyst::OtpRequest.generate!(user:, email: 'new.email@example.com', delivery_channel: :email) }
    let(:variables) { { channel: 'email', value: 'new.email@example.com', otp: '000000' } }

    it 'fails without changing the user or consuming the request' do
      result
      expect(result['errors'].first['message']).to eq(described_class::INVALID_OTP_MESSAGE)
      expect(user.reload.email).not_to eq('new.email@example.com')
      expect(user.otp_requests.active.last).to be_present
    end
  end

  describe 'parallel email and phone verification' do
    let!(:email_request) { Catalyst::OtpRequest.generate!(user:, email: 'new.email@example.com', delivery_channel: :email) }
    let!(:phone_request) { Catalyst::OtpRequest.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone) }

    it 'verifies each channel independently' do
      email_result = CivisApiSchema.execute(
        query, variables: { channel: 'email', value: 'new.email@example.com', otp: email_request.otp.to_s }, context: context
      )
      expect(email_result['errors']).to be_nil
      expect(user.reload.email).to eq('new.email@example.com')
      expect(user.reload.confirmed_at).to be_present
      expect(phone_request.reload).to be_created

      phone_result = CivisApiSchema.execute(
        query, variables: { channel: 'phone', value: '9811112222', otp: phone_request.otp.to_s }, context: context
      )
      expect(phone_result['errors']).to be_nil
      expect(user.reload.phone_number).to eq('+919811112222')
      expect(user.reload.phone_verified_at).to be_present
    end
  end

  describe 'when unauthenticated' do
    let(:context) { {} }
    let!(:request) { Catalyst::OtpRequest.generate!(user:, email: 'new.email@example.com', delivery_channel: :email) }
    let(:variables) { { channel: 'email', value: 'new.email@example.com', otp: request.otp.to_s } }

    it 'returns an authorization error' do
      result
      expect(result.dig('data', 'currentUserVerifyOtp')).to be_nil
      expect(result['errors']).not_to be_empty
    end
  end
end
