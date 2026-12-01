# frozen_string_literal: true

module Users
  class SessionsController < Devise::SessionsController
    layout 'ct_session'
    helper Catalyst::ViewHelpers

    include Catalyst::OtpSessions

    private

    def after_sign_in_redirect_path(user)
      user.ct_role&.default_redirect_path || '/cm_admin/users'
    end
  end
end
