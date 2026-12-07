require 'rails_helper'

RSpec.describe 'Catalyst password management', type: :request do
  include Warden::Test::Helpers

  after { Warden.test_reset! }

  def create_admin_user(password: 'Password@123')
    ct_role = Catalyst::Role.find_or_create_by!(name: 'Admin')
    User.create!(first_name: 'Admin', last_name: 'User', email: Faker::Internet.unique.email,
                 password: password, role: :admin, ct_role: ct_role, confirmed_at: Time.current)
  end

  it 'renders the reset password email form' do
    get reset_password_email_path

    expect(response).to have_http_status(:ok)
  end

  it 'sends a reset password email for an admin user' do
    user = create_admin_user
    allow(Catalyst).to receive(:send_email)

    post send_reset_password_email_path, params: { email: user.email }

    expect(response).to redirect_to(new_user_session_path)
    expect(Catalyst).to have_received(:send_email).with(hash_including(to: user.email, subject: 'Reset your password'))
  end

  it 'updates the signed-in user password' do
    user = create_admin_user
    login_as(user, scope: :user)

    post update_password_path, params: {
      current_password: 'Password@123',
      password: 'NewPassword@123',
      password_confirmation: 'NewPassword@123'
    }

    expect(response.parsed_body['success']).to be(true)
    expect(user.reload.valid_password?('NewPassword@123')).to be(true)
  end

  it 'resets a password through the Catalyst passwords controller' do
    user = create_admin_user
    user.update_columns(reset_password_token: 'raw-reset-token', reset_password_sent_at: Time.current)

    patch user_password_path, params: {
      reset_password_token: 'raw-reset-token',
      password: 'ResetPassword@123',
      password_confirmation: 'ResetPassword@123'
    }

    expect(response).to redirect_to('/users/sign_in')
    expect(user.reload.valid_password?('ResetPassword@123')).to be(true)
    expect(user.reset_password_token).to be_nil
  end
end
