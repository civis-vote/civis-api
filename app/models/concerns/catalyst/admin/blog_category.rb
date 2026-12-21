module Catalyst
  module Admin::BlogCategory
    extend ActiveSupport::Concern

    DETAILS_SECTION = proc do
      section 'Details' do
        form_field :name
        form_field :icon_name, input_type: :string,
                               helper_text: 'Font Awesome icon class shown next to the category name, e.g. fas fa-tag'
        form_field :hex_code, input_type: :string,
                              helper_text: 'Hex colour for the category tag, e.g. #E57373'
      end
    end

    included do
      catalyst do
        actions only: []
        icon_name 'fas fa-tags'

        index do
          page_title 'Blog Categories'

          filter %i[name], :search, placeholder: 'Search'

          column :id
          column :name
          column :icon_name
          column :hex_code
        end

        show page_title: :name do
          tab :profile, '' do
            section 'Blog Category details' do
              field :name
              field :icon_name
              field :hex_code
            end
            use_block Catalyst::Admin::Blocks::LogDetails::SECTION
          end
        end

        new page_title: 'Add Blog Category', page_description: 'Enter all details to add Blog Category' do
          use_block DETAILS_SECTION
        end

        edit page_title: 'Edit Blog Category', page_description: 'Enter all details to edit Blog Category' do
          use_block DETAILS_SECTION
        end
      end
    end
  end
end
