module Catalyst
  module Admin::Blocks
    module BulkActions
      DELETE = proc do |plural:|
        model_class = ar_model
        table_name = model_class.name.underscore.pluralize

        bulk_action name: 'delete', display_name: 'Delete', icon_name: 'fa-solid fa-square-xmark', display_type: :modal,
                    success_message: ->(success) { { body: "Successfully Deleted #{success.size} #{plural}." } },
                    error_message: ->(errors) { { body: BulkActions.error_body(table_name, plural, errors, 'delete') } },
                    modal_configuration: { title: 'Delete', description: "Are you sure you want to Delete selected #{plural}.",
                                           confirmation_text: 'Confirm' } do |id|
          model_class.find(id).destroy
        end
      end

      DUPLICATE = proc do |plural:|
        model_class = ar_model
        table_name = model_class.name.underscore.pluralize

        bulk_action name: 'duplicate', display_name: 'Duplicate', icon_name: 'fa-solid fa-clone', display_type: :modal,
                    success_message: ->(success) { { body: "Successfully duplicated #{success.size} #{plural}." } },
                    error_message: ->(errors) { { body: BulkActions.error_body(table_name, plural, errors, 'duplicate') } },
                    modal_configuration: { title: "Duplicate #{model_class.name}",
                                           description: "Are you sure you want to Duplicate selected #{plural}",
                                           confirmation_text: 'Confirm' } do |id|
          model_class.find(id).tap(&:duplicate)
        end
      end

      def self.error_body(table_name, plural, errors, verb)
        items = errors.map do |error|
          link = "/cm_admin/#{table_name}/#{error.failed_id}"
          "<li><a href='#{link}' target='_blank'>#{error.row_identifier}</a> #{error.error_message}</li>"
        end
        "<p class='mb-0'>Failed to #{verb} #{errors.size} #{plural}.</p>
        <ul>
          #{items.join}
        </ul>"
      end
    end
  end
end
