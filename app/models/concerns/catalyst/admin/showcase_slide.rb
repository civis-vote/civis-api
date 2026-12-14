module Catalyst
  module Admin::ShowcaseSlide
    extend ActiveSupport::Concern

    STATUS_TAG_COLORS = { draft: 'ct-badge-cyan', published: 'ct-badge-green',
                          archived: 'ct-badge-gray' }.freeze

    DETAILS_SECTION = proc do
      section 'Details' do
        form_field :title
        form_field :description, input_type: :rich_text
        form_field :image, input_type: :single_file_upload
        form_field :video_url, label: 'Video URL', helper_text: 'Provide a Youtube video URL for video banners.'
        form_field :cta_label
        form_field :cta_url, label: 'CTA URL'
        form_field :position, input_type: :integer, label: 'Position',
                              helper_text: 'Controls the display order on the Home Page (ascending).'
      end
    end

    included do
      catalyst do
        actions only: []
        icon_name 'fas fa-images'

        sort column: 'position', display_name: 'Position', default: true, default_direction: 'asc'
        sort column: 'created_at', display_name: 'Created At'
        sort column: 'updated_at', display_name: 'Updated At'

        index do
          page_title 'Showcase Slides'

          filter [:title], :search, placeholder: 'Search'
          filter :status, :multi_select, active_by_default: true

          column :id
          column :title
          column :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
          column :position, header: 'Position'
          column :published_at, field_type: :date, format: '%d %b, %Y'
          column :archived_at, field_type: :date, format: '%d %b, %Y'
          column :created_by_full_name, header: 'Created By'
          column :created_at, field_type: :date, format: '%d %b, %Y'
        end

        show page_title: :title do
          use_block Catalyst::Admin::Blocks::Publishable::PUBLISH, model_label: 'Showcase Slide'
          use_block Catalyst::Admin::Blocks::Publishable::ARCHIVE, model_label: 'Showcase Slide'

          tab :profile, '' do
            section 'Slide details' do
              field :title
              field :description
              field :image, field_type: :image, display_if: ->(slide) { slide.image.attached? }
              field :video_url, label: 'Video URL', display_if: ->(slide) { slide.video_url.present? }
              field :cta_label
              field :cta_url, label: 'CTA URL'
              field :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
              field :position, label: 'Position'
            end
            section 'Log Details' do
              field :created_by_full_name, label: 'Created By'
              field :created_at, field_type: :date, format: '%d %b, %Y'
              field :updated_by_full_name, label: 'Updated By'
              field :updated_at, field_type: :date, format: '%d %b, %Y', label: 'Last Updated At'
              field :published_at, field_type: :datetime
              field :archived_at, field_type: :datetime
            end
          end
        end

        new page_title: 'Add Showcase Slide', page_description: 'Enter all details to add Showcase Slide' do
          use_block DETAILS_SECTION
        end

        edit page_title: 'Edit Showcase Slide', page_description: 'Enter all details to edit Showcase Slide' do
          use_block DETAILS_SECTION
        end
      end
    end
  end
end
