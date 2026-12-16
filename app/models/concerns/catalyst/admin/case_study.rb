module Catalyst
  module Admin::CaseStudy
    extend ActiveSupport::Concern

    DETAILS_SECTION = proc do
      section 'Details' do
        form_field :name, input_type: :string
        form_field :ministry_name, input_type: :string
        form_field :no_of_citizens, input_type: :integer
        form_field :url, input_type: :string
        form_field :case_study_type, input_type: :single_select
        form_field :hero_image, input_type: :single_file_upload
        form_field :description, input_type: :rich_text
        form_field :theme_id, input_type: :single_select, helper_method: :select_options_for_theme
        use_block Catalyst::Admin::Blocks::SegmentField::FIELD
      end
    end

    included do
      catalyst do
        actions only: []
        icon_name 'fas fa-file-alt'
        additional_permitted_fields [segment_ids: []]

        index do
          page_title 'Case Studies'

          filter %i[name ministry_name url], :search, placeholder: 'Search'

          column :name
          column :ministry_name
          column :no_of_citizens
          column :url
          column :case_study_type, field_type: :enum
          column :created_by_full_name, header: 'Created By'
        end

        show page_title: :name do
          tab :profile, '' do
            section 'Case Study details' do
              field :name
              field :ministry_name
              field :no_of_citizens
              field :url
              field :case_study_type, field_type: :enum
              field :hero_image, field_type: :image
              field :description, field_type: :rich_text
              field :name, field_type: :association, association_name: :theme, association_type: :belongs_to,
                           label: 'Theme'
              field :created_by_full_name, label: 'Created By'
              field :segment_names, label: 'Segments'
            end
            use_block Catalyst::Admin::Blocks::LogDetails::SECTION
          end
        end

        new page_title: 'Add Case Study', page_description: 'Enter all details to add Case Study' do
          use_block DETAILS_SECTION
        end

        edit page_title: 'Edit Case Study', page_description: 'Enter all details to edit Case Study' do
          use_block DETAILS_SECTION
        end
      end
    end
  end
end
