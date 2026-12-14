require 'rails_helper'

RSpec.describe Catalyst::OtpRequest, type: :model do
  let(:user) do
    User.create!(email: Faker::Internet.unique.email, phone_number: "+9198#{8.times.map { rand(10) }.join}", role: :citizen)
  end

  describe '.generate!' do
    it 'binds a phone request to a pending number that is not on the user' do
      request = described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone)

      expect(request.user_id).to eq(user.id)
      expect(request.phone_number).to eq('+919811112222')
      expect(request.email).to be_nil
    end

    it 'binds an email request to a pending address' do
      request = described_class.generate!(user:, email: 'pending@example.com', delivery_channel: :email)

      expect(request.email).to eq('pending@example.com')
      expect(request.phone_number).to be_nil
    end

    it 'leaves login requests unbound to a specific value' do
      email_request = described_class.generate!(user:, delivery_channel: :email)
      phone_request = described_class.generate!(user:, delivery_channel: :phone)

      expect(email_request.email).to be_nil
      expect(phone_request.phone_number).to be_nil
    end

    it 'delivers a phone request to the pending number' do
      provider = Catalyst.config.otp_delivery_provider
      allow(provider).to receive(:deliver)

      described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone)

      expect(provider).to have_received(:deliver)
        .with(user: user, otp: anything, template: :otp, phone_number: '+919811112222')
    end

    it 'lets the provider fall back to the user number for login requests' do
      provider = Catalyst.config.otp_delivery_provider
      allow(provider).to receive(:deliver)

      described_class.generate!(user:, delivery_channel: :phone)

      expect(provider).to have_received(:deliver)
        .with(user: user, otp: anything, template: :otp, phone_number: nil)
    end

    it 'cancels the previous active request on the same channel' do
      first = described_class.generate!(user:, email: 'first@example.com', delivery_channel: :email)
      second = described_class.generate!(user:, email: 'second@example.com', delivery_channel: :email)

      expect(first.reload).to be_cancelled
      expect(second.reload).to be_created
    end

    it 'keeps the other channel active when a new request is generated' do
      email_request = described_class.generate!(user:, delivery_channel: :email)
      phone_request = described_class.generate!(user:, delivery_channel: :phone)

      expect(email_request.reload).to be_created
      expect(phone_request.reload).to be_created
    end

    it 'rejects more than five requests for the same phone number within 30 seconds' do
      5.times { described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone) }

      expect do
        described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone)
      end.to raise_error(ActiveRecord::RecordInvalid, /resend limit/i)
    end

    it 'applies the resend limit per phone number' do
      5.times { described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone) }

      expect do
        described_class.generate!(user:, phone_number: '+919822223333', delivery_channel: :phone)
      end.not_to raise_error
    end
  end

  describe '.verify?' do
    it 'verifies a pending email request without touching an active phone request' do
      email_request = described_class.generate!(user:, email: 'pending@example.com', delivery_channel: :email)
      phone_request = described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone)

      expect(described_class.verify?(user:, email: 'pending@example.com', otp: email_request.otp.to_s)).to be true

      expect(email_request.reload).to be_verified
      expect(phone_request.reload).to be_created
    end

    it 'verifies a pending phone request without touching an active email request' do
      email_request = described_class.generate!(user:, email: 'pending@example.com', delivery_channel: :email)
      phone_request = described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone)

      expect(described_class.verify?(user:, phone_number: '+919811112222', otp: phone_request.otp.to_s)).to be true

      expect(phone_request.reload).to be_verified
      expect(email_request.reload).to be_created
    end

    it 'does not verify a pending value with another channel request otp' do
      email_request = described_class.generate!(user:, email: 'pending@example.com', delivery_channel: :email)
      described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone)

      expect(described_class.verify?(user:, phone_number: '+919811112222', otp: email_request.otp.to_s)).to be false
    end

    it 'supersedes a superseded request on the same channel' do
      first = described_class.generate!(user:, email: 'first@example.com', delivery_channel: :email)
      second = described_class.generate!(user:, email: 'second@example.com', delivery_channel: :email)

      expect(described_class.verify?(user:, email: 'first@example.com', otp: first.otp.to_s)).to be false
      expect(described_class.verify?(user:, email: 'second@example.com', otp: second.otp.to_s)).to be true
    end

    it 'rejects a wrong otp' do
      request = described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone)

      expect(described_class.verify?(user:, phone_number: '+919811112222', otp: '000000')).to be false
      expect(request.reload).to be_created
    end

    it 'rejects an expired otp' do
      request = described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone)

      travel 16.minutes do
        expect(described_class.verify?(user:, phone_number: '+919811112222', otp: request.otp.to_s)).to be false
      end

      expect(request.reload).to be_time_out
    end

    it 'marks the user channel when a login request is verified' do
      email_request = described_class.generate!(user:, delivery_channel: :email)
      described_class.verify?(user:, otp: email_request.otp.to_s)

      expect(user.reload.confirmed_at).to be_present
      expect(user.phone_verified_at).to be_nil
    end

    it 'marks the phone channel when a phone login request is verified' do
      phone_request = described_class.generate!(user:, delivery_channel: :phone)
      described_class.verify?(user:, otp: phone_request.otp.to_s)

      expect(user.reload.phone_verified_at).to be_present
      expect(user.confirmed_at).to be_nil
    end

    it 'does not mark the channel when the verified value belongs to another user' do
      other = User.create!(email: Faker::Internet.unique.email, role: :citizen)
      request = described_class.generate!(user:, email: other.email, delivery_channel: :email)

      described_class.verify?(user:, email: other.email, otp: request.otp.to_s)

      expect(user.reload.confirmed_at).to be_nil
      expect(other.reload.confirmed_at).to be_nil
    end

    it 'does not mark the channel for a pending value that is not on the user' do
      request = described_class.generate!(user:, phone_number: '+919811112222', delivery_channel: :phone)

      described_class.verify?(user:, phone_number: '+919811112222', otp: request.otp.to_s)

      expect(user.reload.phone_verified_at).to be_nil
    end
  end
end
