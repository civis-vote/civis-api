module Catalyst
  module Admin::Blocks
    module LogDetails
      SECTION = proc do
        section 'Log Details' do
          field :created_at, field_type: :date, format: '%d %b, %Y'
          field :updated_at, field_type: :date, format: '%d %b, %Y', label: 'Last Updated At'
        end
      end
    end
  end
end
