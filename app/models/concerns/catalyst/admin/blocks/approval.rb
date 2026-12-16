module Catalyst
  module Admin::Blocks
    module Approval
      APPROVE = proc do |approve_if:|
        model_class = ar_model
        custom_action name: 'Approve', route_type: 'member', verb: 'patch', path: ':id/approve',
                      icon_name: 'fa-regular fa-circle-check', display_type: :button,
                      display_if: approve_if do
          model_class.find(params[:id]).tap(&:approve)
        end
      end

      REJECT = proc do |reject_if:|
        model_class = ar_model
        custom_action name: 'Reject', route_type: 'member', verb: 'patch', path: ':id/reject',
                      icon_name: 'fa-solid fa-ban', display_type: :button,
                      display_if: reject_if do
          model_class.find(params[:id]).tap(&:reject)
        end
      end
    end
  end
end
