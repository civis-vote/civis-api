module Catalyst
  module Admin::Respondent
    extend ActiveSupport::Concern

    included do
      catalyst do
        actions only: %i[index destroy]
        icon_name 'far fa-newspaper'
        visible_on_sidebar false

        index do
          page_title 'Respondents'

          filter %i[id user_id], :search, placeholder: 'Search'

          column :id
          column :user_email, header: 'User'
          column :created_at, field_type: :date, format: '%d %b, %Y'
        end
      end
    end
  end
end
