module Catalyst
  module Admin::Department
    extend ActiveSupport::Concern

    STATUS_TAG_COLORS = { approved: 'ct-badge-green', not_approved: 'ct-badge-red' }.freeze

    DETAILS_SECTION = proc do
      section 'Details' do
        form_field :name, input_type: :string
        form_field :logo, input_type: :single_file_upload
        alert_box type: :info, body: 'Only JPEG and PNG files are supported for Logo'
        form_field :name_hindi, input_type: :string, label: 'Name in Hindi'
        form_field :name_odia, input_type: :string, label: 'Name in Odia'
        form_field :name_marathi, input_type: :string, label: 'Name in Marathi'
        form_field :name_kannada, input_type: :string, label: 'Name in Kannada'
        form_field :level, input_type: :single_select
        form_field :location_id, input_type: :single_select, helper_method: :select_options_for_location
        use_block Catalyst::Admin::Blocks::SegmentField::FIELD
        form_field :theme_ids, input_type: :multi_select, helper_method: :select_options_for_theme, label: 'Themes'
        nested_form_field :department_contacts, label: 'Contacts' do
          form_field :contact_type, input_type: :single_select
          form_field :email
          form_field :name
          form_field :designation
        end
      end
    end

    included do
      catalyst do
        actions only: []
        icon_name 'fas fa-suitcase'
        additional_permitted_fields [segment_ids: [], theme_ids: []]
        sort column: 'created_at', display_name: 'Created At', default: true, default_direction: 'desc'
        sort column: 'updated_at', display_name: 'Updated At'
        sort column: 'consultations_consultation_responses_count', display_name: 'Response Count',
             sort_with: :sort_by_responses_count

        index do
          page_title 'Departments'

          filter %i[name], :search, placeholder: 'Search'
          filter :status, :single_select, helper_method: :department_approval_filter_options, filter_with: :status_filter, active_by_default: true
          filter :level, :multi_select, active_by_default: true
          filter :location_id, :multi_select, helper_method: :select_options_for_location

          use_block Catalyst::Admin::Blocks::Approval::APPROVE, approve_if: ->(obj) { obj.status == 'not_approved' }
          use_block Catalyst::Admin::Blocks::Approval::REJECT, reject_if: ->(obj) { obj.status == 'approved' }

          column :name
          column :created_by_full_name, header: 'Created By'
          column :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
          column :location_name, header: 'Location'
        end

        show page_title: :name do
          use_block Catalyst::Admin::Blocks::BulkActions::DELETE, plural: 'Departments'
          use_block Catalyst::Admin::Blocks::BulkActions::DUPLICATE, plural: 'Departments'

          tab :profile, '' do
            section 'Department details' do
              field :name
              field :logo, field_type: :image
              field :name_hindi, label: 'Name in Hindi'
              field :name_odia, label: 'Name in Odia'
              field :name_marathi, label: 'Name in Marathi'
              field :name_kannada, label: 'Name in Kannada'
              field :level, field_type: :enum
              field :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
              field :location_name, label: 'Location'
              field :segment_names, label: 'Segments'
              field :theme_names, label: 'Themes'
              field :created_by_full_name, label: 'Created By'
              nested_form_field :department_contacts, label: 'Contacts' do
                field :contact_type, field_type: :enum
                field :email
                field :name
                field :designation
              end
            end
            use_block Catalyst::Admin::Blocks::LogDetails::SECTION
          end
          tab :consultations, 'consultations', associated_model: :consultations, layout_type: 'ct_association_index' do
            column :title
            column :status, field_type: :badge, badge_class: Catalyst::Admin::Consultation::STATUS_TAG_COLORS
            column :response_deadline, field_type: :date, format: '%d %b, %Y'
            column :created_by_full_name, header: 'Created By'
          end
        end

        new page_title: 'Add Department', page_description: 'Enter all details to add Department' do
          use_block DETAILS_SECTION
        end

        edit page_title: 'Edit Department', page_description: 'Enter all details to edit Department' do
          use_block DETAILS_SECTION
        end
      end
    end
  end
end
