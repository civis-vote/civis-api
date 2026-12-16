module Catalyst
  module Admin::Constant
    extend ActiveSupport::Concern

    DETAILS_SECTION = proc do
      section 'Details' do
        form_field :name, input_type: :string
        form_field :constant_type, input_type: :single_select
      end
    end

    included do
      catalyst do
        actions only: []
        icon_name 'fas fa-tags'

        index do
          page_title 'Constants'

          filter :constant_type, :multi_select
          filter %i[name], :search, placeholder: 'Search'

          column :name
          column :constant_type, field_type: :enum
          column :created_at, field_type: :date, format: '%d %b, %Y'
        end

        show page_title: :name do
          section 'Constant details' do
            field :name
            field :constant_type, field_type: :enum
          end
          use_block Catalyst::Admin::Blocks::LogDetails::SECTION
        end

        new page_title: 'Add Constant', page_description: 'Enter all details to add Constant' do
          use_block DETAILS_SECTION
        end

        edit page_title: 'Edit Constant', page_description: 'Enter all details to edit Constant' do
          use_block DETAILS_SECTION
        end
      end
    end
  end
end
