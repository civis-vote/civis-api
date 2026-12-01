module Catalyst
  module Admin::ResponseRound
    extend ActiveSupport::Concern

    included do
      catalyst do
        actions only: %i[index show delete custom_action_modal export history]
        icon_name 'far fa-newspaper'
        visible_on_sidebar false

        index do
          page_title 'Response Rounds'

          filter %i[id], :search, placeholder: 'Search'

          column :id
          column :created_at, field_type: :date, format: '%d %b, %Y'
        end

        show page_title: :id do
          tab :profile, '' do
            section 'Response Round details' do
              field :id, label: 'ID'
              field :created_at, field_type: :date, format: '%d %b, %Y'
            end
            section 'Log Details' do
              field :created_at, field_type: :date, format: '%d %b, %Y'
              field :updated_at, field_type: :date, format: '%d %b, %Y', label: 'Last Updated At'
            end
          end

          tab :questions, 'questions', associated_model: 'questions', layout_type: 'ct_association_index' do
            column :position
            column :question_text
            column :is_optional, field_type: :boolean, header: 'Optional?'
            column :question_type, field_type: :enum
            column :conditional_question?, field_type: :boolean
          end
        end
      end
    end
  end
end
