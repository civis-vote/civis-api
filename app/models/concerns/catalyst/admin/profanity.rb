module Catalyst
  module Admin::Profanity
    extend ActiveSupport::Concern

    DETAILS_SECTION = proc do
      section 'Details' do
        form_field :profane_word, input_type: :string
      end
    end

    included do
      catalyst do
        actions only: []
        icon_name 'far fa-newspaper'
        index do
          page_title 'Profanities'

          filter %i[profane_word], :search, placeholder: 'Search'

          importable class_name: 'ImportProfanity', importer_type: 'custom_importer',
                     sample_file_path: '/csv_import_templates/profanity.csv'

          column :profane_word
          column :created_by_full_name, header: 'Created By'
        end

        show page_title: :profane_word do
          tab :profile, '' do
            section 'Profanity details' do
              field :profane_word
              field :created_by_full_name, label: 'Created By'
            end
            use_block Catalyst::Admin::Blocks::LogDetails::SECTION
          end
        end

        new page_title: 'Add Profanity', page_description: 'Enter all details to add Profanity' do
          use_block DETAILS_SECTION
        end

        edit page_title: 'Edit Profanity', page_description: 'Enter all details to edit Profanity' do
          use_block DETAILS_SECTION
        end
      end
    end
  end
end
