require 'rails_helper'

RSpec.describe GupshupWhatsappDelivery do
  let(:delivery) do
    described_class.new.tap { |service| service.instance_variable_set(:@templates, { otp: 'template-id' }) }
  end
  let(:user) { User.create!(phone_number: '+919876501234', role: :citizen) }

  before { allow(delivery).to receive(:send_message) }

  it 'sends to the user phone number when no raw number is given' do
    delivery.deliver(user:, otp: 123_456, template: :otp)

    expect(delivery).to have_received(:send_message).with(hash_including(phone_number: user.phone_number))
  end

  it 'sends to the raw number for a pending value that is not on the user' do
    delivery.deliver(user:, phone_number: '+919811112222', otp: 123_456, template: :otp)

    expect(delivery).to have_received(:send_message).with(hash_including(phone_number: '+919811112222'))
  end

  it 'raises when no phone number can be resolved' do
    expect { delivery.deliver(otp: 123_456, template: :otp) }.to raise_error(/Phone number is required/)
  end
end
