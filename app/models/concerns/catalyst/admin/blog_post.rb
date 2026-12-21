module Catalyst
  module Admin::BlogPost
    extend ActiveSupport::Concern

    STATUS_TAG_COLORS = { draft: 'ct-badge-cyan', published: 'ct-badge-green',
                          archived: 'ct-badge-gray' }.freeze

    DETAILS_SECTION = proc do |slug_field: false|
      section 'Details' do
        form_field :title
        form_field :slug if slug_field
        form_field :description, input_type: :text, helper_text: 'Short excerpt shown on blog cards'
        form_field :content, input_type: :rich_text
        form_field :featured_image, input_type: :single_file_upload
        form_field :blog_category_id, input_type: :single_select, label: 'Category',
                                      helper_method: :select_options_for_blog_category,
                                      can_create_new_entity: { model: 'BlogCategory' }
      end
    end

    included do
      catalyst do
        actions only: []
        icon_name 'fas fa-newspaper'

        index do
          page_title 'Blog Posts'

          filter %i[title description], :search, placeholder: 'Search'
          filter :status, :multi_select, active_by_default: true
          filter :blog_category_id, :single_select, helper_method: :select_options_for_blog_category,
                                                   placeholder: 'Blog Category'

          column :id
          column :title
          column :slug
          column :blog_category_name, header: 'Category'
          column :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
          column :published_at, field_type: :date, format: '%d %b, %Y'
          column :created_by_full_name, header: 'Author'
          column :created_at, field_type: :date, format: '%d %b, %Y'
        end

        show page_title: :title do
          use_block Catalyst::Admin::Blocks::Publishable::PUBLISH, model_label: 'Blog Post'
          use_block Catalyst::Admin::Blocks::Publishable::ARCHIVE, model_label: 'Blog Post'

          tab :profile, '' do
            section 'Blog Post details' do
              field :title
              field :slug
              field :description
              field :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
              field :content, field_type: :rich_text
              field :featured_image, field_type: :image, display_if: ->(post) { post.featured_image.attached? }
              field :blog_category_name, label: 'Category'
            end
            section 'Log Details' do
              field :created_by_full_name, label: 'Author'
              field :created_at, field_type: :date, format: '%d %b, %Y'
              field :updated_by_full_name, label: 'Updated By'
              field :updated_at, field_type: :date, format: '%d %b, %Y', label: 'Last Updated At'
              field :published_at, field_type: :datetime
              field :archived_at, field_type: :datetime
            end
          end
        end

        new page_title: 'Add Blog Post', page_description: 'Enter all details to add Blog Post' do
          use_block DETAILS_SECTION
        end

        edit page_title: 'Edit Blog Post', page_description: 'Enter all details to edit Blog Post' do
          use_block DETAILS_SECTION, slug_field: true
        end
      end
    end
  end
end
