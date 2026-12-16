module Catalyst
  module Admin::Blocks
    module Publishable
      PUBLISH = proc do |model_label:|
        model_class = ar_model
        custom_action name: 'publish', route_type: 'member', verb: 'patch', path: ':id/publish',
                      icon_name: 'fa-solid fa-check', display_type: :modal,
                      modal_configuration: {
                        title: "Publish #{model_label}",
                        description: "Are you sure you want to publish this #{model_label.downcase}?",
                        confirmation_text: 'Publish'
                      },
                      display_if: ->(record) { record.draft? || record.archived? } do
          model_class.find(params[:id]).tap(&:publish)
        end
      end

      ARCHIVE = proc do |model_label:|
        model_class = ar_model
        custom_action name: 'archive', route_type: 'member', verb: 'patch', path: ':id/archive',
                      icon_name: 'fa-solid fa-box-archive', display_type: :modal,
                      modal_configuration: {
                        title: "Archive #{model_label}",
                        description: "Are you sure you want to archive this #{model_label.downcase}?",
                        confirmation_text: 'Archive'
                      },
                      display_if: lambda(&:published?) do
          model_class.find(params[:id]).tap(&:archive)
        end
      end
    end
  end
end
