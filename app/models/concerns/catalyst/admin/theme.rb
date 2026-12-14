module Catalyst
  module Admin::Theme
    extend ActiveSupport::Concern
    STATUS_TAG_COLORS = { active: 'ct-badge-green', disabled: 'ct-badge-red' }.freeze

    DETAILS_SECTION = proc do
      section 'Details' do
        form_field :name, input_type: :string
        form_field :icon_name, input_type: :string,
                               helper_text: 'Font Awesome icon class shown next to the theme name, e.g. fas fa-tag'
      end
    end

    included do
      catalyst do
        actions only: []
        icon_name 'fas fa-tags'

        index do
          page_title 'Themes'

          filter [:name], :search, placeholder: 'Search'

          column :name
          column :icon_name
          column :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
        end

        show page_title: :name do
          use_block Catalyst::Admin::Blocks::StatusToggle::DISABLE, subject: 'theme'
          use_block Catalyst::Admin::Blocks::StatusToggle::ACTIVATE, subject: 'theme'

          tab :profile, '' do
            section 'Theme details' do
              field :name
              field :icon_name
              field :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
            end
            use_block Catalyst::Admin::Blocks::LogDetails::SECTION
          end
        end

        new page_title: 'Add Theme', page_description: 'Enter all details to add Theme' do
          use_block DETAILS_SECTION
        end

        edit page_title: 'Edit Theme', page_description: 'Enter all details to edit Theme' do
          use_block DETAILS_SECTION
        end
      end
    end
  end
end
