module Catalyst
  module Admin::GlossaryWordConsultationMapping
    extend ActiveSupport::Concern

    included do
      catalyst do
        actions only: []
        icon_name 'fas fa-tags'
        visible_on_sidebar false

        index do
          page_title 'Glossary Consultation Words'

          column :consultation_title
          column :glossary_word, header: 'Word'
        end

        show page_title: :consultation_title do
          tab :profile, '' do
            section 'Glossary Consultation Word details' do
              field :consultation_title
              field :glossary_word, label: 'Word'
            end
            section 'Log Details' do
              field :created_at, field_type: :date, format: '%d %b, %Y'
              field :updated_at, field_type: :date, format: '%d %b, %Y', label: 'Last Updated At'
            end
          end
        end

        new page_title: 'Add Glossary Consultation Word', page_description: 'Enter all details to add Glossary Consultation Word' do
          section 'Details' do
            form_field :consultation_id, input_type: :single_select, helper_method: :select_options_for_consultation
          end
        end

        edit page_title: 'Edit Glossary Consultation Word', page_description: 'Enter all details to edit Glossary Consultation Word' do
          section 'Details' do
            form_field :consultation_id, input_type: :single_select, helper_method: :select_options_for_consultation
          end
        end
      end
    end
  end
end
