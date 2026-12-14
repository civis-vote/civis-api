module Catalyst
  module Admin::Blocks
    module StatusToggle
      DISABLE = proc do |subject:|
        model_class = ar_model
        custom_action name: "disable_#{subject}", route_type: 'member', verb: 'patch', icon_name: 'fa-solid fa-ban',
                      display_if: lambda(&:active?),
                      modal_configuration: { title: "Disable #{subject.capitalize}", confirmation_text: 'Confirm',
                                             description: "Are you sure you want to disable this #{subject}?" },
                      path: ":id/disable_#{subject}", display_type: :modal do
          model_class.find(params[:id]).tap(&:disabled!)
        end
      end

      ACTIVATE = proc do |subject:|
        model_class = ar_model
        custom_action name: "activate_#{subject}", route_type: 'member', verb: 'patch', icon_name: 'fa-regular fa-circle-check',
                      display_if: lambda(&:disabled?),
                      modal_configuration: { title: "Activate #{subject.capitalize}", confirmation_text: 'Confirm',
                                             description: "Are you sure you want to activate this #{subject}?" },
                      path: ":id/activate_#{subject}", display_type: :modal do
          model_class.find(params[:id]).tap(&:active!)
        end
      end
    end
  end
end
