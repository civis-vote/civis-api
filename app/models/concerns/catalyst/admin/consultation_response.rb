module Catalyst
  module Admin::ConsultationResponse
    extend ActiveSupport::Concern

    included do
      catalyst do
        actions only: %i[index show delete custom_action_modal export history]
        icon_name 'far fa-newspaper'
        policy_scopes [{ scope_name: 'organisation_only', display_name: 'Organisation Only' }]

        index do
          page_title 'Consultation Responses'

          filter :theme, :multi_select, helper_method: :select_options_for_theme, filter_with: :theme_filter, active_by_default: true
          filter :department, :multi_select, helper_method: :select_options_for_department,
                                                    filter_with: :department_filter, active_by_default: true
          filter :created_at, :date, placeholder: 'Created at'
          filter :updated_at, :date, placeholder: 'Updated at'

          importable class_name: 'ImportConsultationResponse', importer_type: 'custom_importer',
                     sample_file_path: '/csv_import_templates/consultation_response.csv'

          use_block Catalyst::Admin::Blocks::Approval::APPROVE, approve_if: ->(obj) { obj.under_review? || obj.unacceptable? }
          use_block Catalyst::Admin::Blocks::Approval::REJECT, reject_if: ->(obj) { obj.under_review? || obj.acceptable? }

          column :id
          column :consultation_title
          column :user_response
          column :response_language, field_type: :enum, header: 'Language'
          column :user_full_name, header: 'Given by'
          column :response_status, header: 'Status', field_type: :enum
          column :responder_email, header: 'User Email Address (Responder\'s Email)'
        end

        show page_title: :id do
          tab :profile, '' do
            section 'Consultation Response Details' do
              field :consultation_title
              field :user_response
              field :user_full_name, label: 'Given by'
              field :response_status, label: 'Status', field_type: :enum
            end
            use_block Catalyst::Admin::Blocks::LogDetails::SECTION
          end
        end
      end
    end
  end
end
