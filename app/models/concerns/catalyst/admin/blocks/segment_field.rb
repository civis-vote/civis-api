module Catalyst
  module Admin::Blocks
    module SegmentField
      FIELD = proc do
        form_field :segment_ids, input_type: :multi_select, helper_method: :select_options_for_segment,
                                 display_if: ->(_) { ::Current.user&.role?('super_admin') }, label: 'Segments'
      end
    end
  end
end
