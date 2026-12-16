module Catalyst
  module Admin::TeamMember
    extend ActiveSupport::Concern

    STATUS_TAG_CLASS = { :active => 'ct-badge-green', :inactive => 'ct-badge-gray' }.freeze

    DETAILS_SECTION = proc do
      section 'Details' do
        alert_box type: :info, body: 'Only JPEG and PNG are supported for Profile Picture.'
        form_field :profile_picture, input_type: :single_file_upload
        form_field :name, input_type: :string
        form_field :designation, input_type: :string
        form_field :linkedin_url, input_type: :string, label: 'LinkedIn URL'
        form_field :member_type, input_type: :single_select
        form_field :status, input_type: :single_select
      end
    end

    included do
      catalyst do
        actions only: []
        icon_name 'fas fa-users'
        additional_permitted_fields [segment_ids: []]

        index do
          page_title 'Team Members'

          filter [:name, :designation], :search, placeholder: 'Search team members'

          column :profile_picture, field_type: :image
          column :name
          column :designation
          column :member_type, field_type: :enum
          column :status, field_type: :badge, badge_class: STATUS_TAG_CLASS
        end

        show page_title: :name do
          tab :profile, '' do
            section 'Member Details' do
              field :profile_picture, field_type: :image
              field :name
              field :designation
              field :linkedin_url
              field :member_type, field_type: :enum
              field :status, field_type: :badge, badge_class: STATUS_TAG_CLASS
            end

            use_block Catalyst::Admin::Blocks::LogDetails::SECTION
          end
        end

        new page_title: 'Add Member',
               page_description: 'Enter details to add a team or advisory member' do
          use_block DETAILS_SECTION
        end

        edit page_title: 'Edit Member',
                page_description: 'Update team member details' do
          use_block DETAILS_SECTION
        end
      end
    end
  end
end
