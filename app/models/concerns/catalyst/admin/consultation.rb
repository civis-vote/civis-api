module Catalyst
  module Admin::Consultation
    extend ActiveSupport::Concern

    STATUS_TAG_COLORS = { submitted: 'ct-badge-cyan', published: 'ct-badge-green', rejected: 'ct-badge-red', expired: 'ct-badge-gray' }.freeze

    included do
      catalyst do
        actions only: []
        additional_permitted_fields [{ segment_ids: [], area_of_impact_ids: [], theme_ids: [], blog_post_ids: [] }]
        icon_name 'fas fa-clipboard-list'
        policy_scopes [
          { scope_name: 'organisation_only', display_name: 'Organisation Only' }
        ]
        sort column: 'created_at', display_name: 'Created At', default: true, default_direction: 'desc'
        sort column: 'updated_at', display_name: 'Updated At'
        sort column: 'consultation_responses_count', display_name: 'Response Count'

        index view_type: :kanban_view do
          page_title 'Consultations'
          kanban_view 'status'

          filter %i[title title_hindi title_odia title_marathi external_import_id], :search, placeholder: 'Search'
          filter :status, :multi_select, active_by_default: true
          filter :response_deadline, :date, active_by_default: true
          filter :visibility, :multi_select, active_by_default: true
          filter :theme_ids, :multi_select, helper_method: :select_options_for_theme, filter_with: :theme_filter
          filter :review_type, :multi_select
          filter :created_by_id, :multi_select, helper_method: :select_options_for_admin_panel_user
          filter :area_of_impact_ids, :multi_select, helper_method: :select_options_for_area_of_impact,
                                                     filter_with: :area_of_impact_filter, display_name: 'Area of Impact'

          custom_action name: 'ingest_firecrawl_results', display_name: 'Ingest Firecrawl Results',
                        route_type: 'collection', verb: 'post', path: 'ingest_firecrawl_results',
                        icon_name: 'fa-solid fa-file-import', display_type: :form_modal,
                        modal_configuration: { title: 'Ingest Firecrawl Results', confirmation_text: 'Import' },
                        success_message: lambda { |_|
                          { header: 'Firecrawl results queued',
                            body: 'The Firecrawl results are being ingested in the background. Check File Imports ' \
                                  'for the result and any rows that failed.' }
                        } do
            form do
              section '' do
                alert_box type: :info,
                          body: 'Upload a CSV or Excel file of consultations. Required columns: Consultation Title, ' \
                                'Deadline, Department, Source PDF URL and Generate AI Summary (Yes/No). ' \
                                'Source PDFs are downloaded, and an AI summary is generated when ' \
                                'Generate AI Summary is Yes. Template: /csv_import_templates/consultations.csv'
                form_field :firecrawl_results_file, input_type: :single_file_upload, label: 'CSV or Excel file',
                                                    is_required: true
              end
            end
            on_submit do
              ::Catalyst::FileImport.create!(associated_model_name: 'Consultation', added_by: ::Current.user,
                                             action_name: 'ingest_firecrawl_results', import_type: :custom_importer,
                                             importer_class_name: 'IngestFirecrawlResult',
                                             import_file: params.dig(:consultation, :firecrawl_results_file))
            end
          end

          custom_action name: 'publish', route_type: 'member', verb: 'patch', path: ':id/publish',
                        icon_name: 'fa-solid fa-check', display_type: :button,
                        display_if: ->(consultation) { consultation.submitted? || consultation.rejected? } do
            consultation = ::Consultation.find(params[:id])
            consultation.publish
            consultation
          end

          custom_action name: 'reject', route_type: 'member', verb: 'patch', path: ':id/reject',
                        icon_name: 'fa-solid fa-ban', display_type: :button,
                        display_if: ->(consultation) { consultation.published? } do
            consultation = ::Consultation.find(params[:id])
            consultation.reject
            consultation
          end

          custom_action name: 'mark_featured', route_type: 'member', verb: 'patch', path: ':id/feature',
                        icon_name: 'fa-solid fa-star', display_type: :button,
                        display_if: ->(consultation) { !consultation.is_featured && consultation.public_consultation? } do
            consultation = ::Consultation.find(params[:id])
            consultation.update!(is_featured: true)
            consultation
          end

          custom_action name: 'un_feature', route_type: 'member', verb: 'patch', path: ':id/unfeature',
                        icon_name: 'fa-solid fa-ban', display_type: :button,
                        display_if: ->(consultation) { consultation.is_featured && consultation.public_consultation? } do
            consultation = ::Consultation.find(params[:id])
            consultation.update!(is_featured: false)
            consultation
          end

          custom_action name: 'create_response_round', route_type: 'member', verb: 'patch', path: ':id/create_response_round',
                        icon_name: 'fa-solid fa-timer', display_type: :button,
                        display_if: ->(obj) { obj.can_extend_deadline_or_create_response_round? } do
            consultation = ::Consultation.find(params[:id])
            consultation.create_response_round
            consultation
          end

          custom_action name: 'export_responses', route_type: 'member', verb: 'get', path: ':id/export_response',
                        icon_name: 'fa-solid fa-file-export', display_type: :button do
            @consultation = ::Consultation.find(params[:id])
            file_export = ::Catalyst::FileExport.create!(associated_model_name: @consultation.class.name, exported_by: ::Current.user,
                                                 expires_at: DateTime.now + 1.day, export_type: :custom_export,
                                                 associated_model_id: @consultation.id, action_name: 'export_responses')
            ::ConsultationResponsesExportJob.perform_later(file_export:)
            @consultation
          end

          custom_action name: 'extract_clauses', route_type: 'member', verb: 'patch', path: ':id/extract_clauses',
                        icon_name: 'fa-solid fa-magic', display_type: :button,
                        display_if: ->(consultation) { consultation.consultation_pdf.attached? },
                        success_message: lambda { |_|
                          { header: 'Clause Extraction Started', body: 'Clause extraction is in progress. Please refresh in a few minutes to see extracted clauses.' }
                        } do
            consultation = ::Consultation.find(params[:id])
            consultation.extract_clauses
            consultation
          end

          custom_action name: 'summarise_pdf', display_name: 'Summarise PDF', route_type: 'member', verb: 'patch',
                        path: ':id/summarise_pdf', icon_name: 'fa-solid fa-magic',
                        display_type: :button,
                        display_if: ->(consultation) { consultation.consultation_pdf.attached? },
                        success_message: lambda { |_|
                          { header: 'Summarisation Started', body: 'AI summarisation is in progress. Please refresh in a few minutes to see the summary.' }
                        } do
            consultation = ::Consultation.find(params[:id])
            consultation.summarise_pdf
            consultation
          end

          column :id
          column :title, card_title: true
          column :consultation_logo, field_type: :image, card_image: true
          column :department_name, header: 'Department'
          column :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
          column :theme_names, header: 'Themes'
          column :response_deadline, field_type: :date, format: '%d %b, %Y', card_footer: true
          column :created_at, field_type: :date, format: '%d %b, %Y'
          column :created_by_full_name, header: 'Created By'
          column :responses_count
          column :url, header: 'Consultation PDF'
          column :english_summary_text, header: 'English Summary', viewable: false
          column :hindi_summary_text, header: 'Hindi Summary', viewable: false
          column :odia_summary_text, header: 'Odia Summary', viewable: false
          column :marathi_summary_text, header: 'Marathi Summary', viewable: false
          column :kannada_summary_text, header: 'Kannada Summary', viewable: false
        end

        show page_title: :title do
          custom_action name: 'extend_deadline', route_type: 'member', verb: 'patch', icon_name: 'fa-solid fa-timer',
                        path: ':id/extend_deadline', display_type: :form_modal,
                        display_if: ->(obj) { obj.can_extend_deadline_or_create_response_round? } do
            form do
              section '' do
                form_field :response_deadline, input_type: :date
              end
            end
            on_submit do
              consultation = ::Consultation.find(params[:id])
              consultation.update!(response_deadline: params.dig(:consultation, :response_deadline))
              consultation.publish
              consultation
            end
          end

          custom_action name: 'invite_respondent', route_type: 'member', verb: 'patch', icon_name: 'fa-solid fa-envelope',
                        modal_configuration: { title: 'Invite Respondent', confirmation_text: 'Invite' },
                        path: ':id/invite_respondent', display_type: :form_modal,
                        display_if: ->(obj) { obj.private_consultation? } do
            form do
              section '' do
                form_field :respondent_emails, input_type: :string,
                                               helper_text: 'Enter email addresses separated by commas, e.g. email1@example.com,email2@example.com'
              end
            end
            on_submit do
              consultation = ::Consultation.find(params[:id])
              organisation = consultation.organisation
              emails = params.dig(:consultation, :respondent_emails).split(",").map(&:strip)
              respondent_ids = ::Respondent.joins(:user).where(user: { email: emails }).pluck(:id)
              ::Respondent.invite_respondent(consultation, organisation, respondent_ids, emails, ::Current.user)
              consultation
            end
          end

          bulk_action name: 'delete', display_name: 'Delete', icon_name: 'fa-solid fa-square-xmark', display_type: :modal,
                      success_message: ->(success) { { body: "Successfully Deleted #{success.size} Consultations." } },
                      error_message: lambda { |errors|
                        { body:
                          "<p class='mb-0'>Failed to delete #{errors.size} consultations.</p>
                        <ul>
                          #{errors.map do |error|
                            "<li><a href='/cm_admin/consultations/#{error.failed_id}' target='_blank'>#{error.row_identifier}</a> #{error.error_message}</li>"
                          end.join}
                        </ul>" }
                      },
                      modal_configuration: { title: 'Delete', description: 'Are you sure you want to Delete selected Consultations.',
                                             confirmation_text: 'Confirm' } do |id|
            ::Consultation.find(id).destroy
          end

          bulk_action name: 'duplicate', display_name: 'Duplicate', icon_name: 'fa-solid fa-clone', display_type: :modal,
                      success_message: ->(success) { { body: "Successfully duplicated #{success.size} Consultations." } },
                      error_message: lambda { |errors|
                        { body:
                          "<p class='mb-0'>Failed to duplicate #{errors.size} Consultations.</p>
                        <ul>
                          #{errors.map do |error|
                            "<li><a href='/cm_admin/consultations/#{error.failed_id}' target='_blank'>#{error.row_identifier}</a> #{error.error_message}</li>"
                          end.join}
                        </ul>" }
                      },
                      modal_configuration: { title: 'Duplicate Consultation', description: 'Are you sure you want to Duplicate selected Consultations',
                                             confirmation_text: 'Confirm' } do |id|
            @consultation = ::Consultation.find(id)
            @consultation.duplicate
            @consultation
          end

          tab :profile, '' do
            section 'Consultation details' do
              field :id, label: 'Consultation ID'
              field :external_import_id, label: 'External Import ID', display_if: ->(record) { record.external_import_id.present? }
              field :title
              field :title_hindi, label: 'Title in Hindi'
              field :title_odia, label: 'Title in Odia'
              field :title_marathi, label: 'Title in Marathi'
              field :title_kannada, label: 'Title in Kannada'
              field :theme_names, label: 'Themes'
              field :consultation_feedback_email
              field :officer_name, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
              field :officer_designation, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
              field :url, label: 'URL of Consultation PDF'
              field :department_name, label: 'Department'
              field :organisation_name, label: 'Organisation', display_if: ->(record) { record.organisation_id.present? }
              field :review_type, field_type: :enum, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
              field :visibility, field_type: :enum, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
              field :response_deadline, field_type: :datetime, timezone: 'Asia/Kolkata'
              field :show_discuss_section, field_type: :boolean
              field :status, field_type: :badge, badge_class: STATUS_TAG_COLORS
              field :feedback_url, label: 'Consultation Page', field_type: :link
              field :response_url, label: 'Consultation Summary', field_type: :link, display_if: lambda { |_|
                !::Current.user&.role?('organisation_employee')
              }
              field :consultation_logo, field_type: :image, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
              field :consultation_pdf, field_type: :attachment, label: 'Consultation PDF'
              field :is_satisfaction_rating_optional, field_type: :boolean,
                                                      display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
              field :show_satisfaction_rating, field_type: :boolean, label: 'Show Satisfaction Rating Question?'
              field :question_flow, field_type: :enum
              field :area_of_impact_names, label: 'Area of Impact'
              field :segment_names, label: 'Segments'
              field :created_by_full_name, label: 'Created By'
            end
            section 'Summary' do
              field :ai_summary, field_type: :rich_text, label: 'AI Summary'
              field :english_summary, field_type: :rich_text
              field :hindi_summary, field_type: :rich_text
              field :odia_summary, field_type: :rich_text
              field :marathi_summary, field_type: :rich_text
              field :kannada_summary, field_type: :rich_text
            end

            section 'Response Summary' do
              field :english_response_summary, field_type: :rich_text
              field :hindi_response_summary, field_type: :rich_text
              field :odia_response_summary, field_type: :rich_text
              field :marathi_response_summary, field_type: :rich_text
              field :kannada_response_summary, field_type: :rich_text
            end

            section 'Thank You Message', display_if: ->(_) { !::Current.user&.role?('organisation_employee') } do
              field :response_submission_message, field_type: :rich_text
            end
            section 'Timeline' do
              field :published_at, field_type: :datetime, label: 'Published At', timezone: 'Asia/Kolkata'
              field :feedback_submitted_at, field_type: :datetime, label: 'Feedback Submitted At', timezone: 'Asia/Kolkata'
              field :acknowledged_at, field_type: :datetime, label: 'Acknowledged At', timezone: 'Asia/Kolkata'
              field :policy_released_at, field_type: :datetime, label: 'Policy Released At', timezone: 'Asia/Kolkata'
            end
            section 'Log Details' do
              field :created_at, field_type: :date, format: '%d %b, %Y'
              field :updated_at, field_type: :date, format: '%d %b, %Y', label: 'Last Updated At'
            end
          end
          tab :response_rounds, 'response_rounds', associated_model: 'response_rounds',
                                                   layout_type: 'ct_association_index' do
            column :id
            column :created_at, field_type: :date, format: '%d %b, %Y'
          end
          tab :responses, 'responses', associated_model: 'responses', layout_type: 'ct_association_index',
                                       associated_model_name: 'ConsultationResponse' do
            column :id
            column :user_response
            column :response_language, field_type: :enum, header: 'Language'
            column :user_full_name, header: 'Given by'
            column :response_status, header: 'Status', field_type: :enum
            column :responder_email, header: 'Email'
          end
          tab :respondents, 'respondents', associated_model: 'respondents', layout_type: 'ct_association_index' do
            column :id
            column :user_email, header: 'User'
            column :created_at, field_type: :date, format: '%d %b, %Y'
          end
          tab :clauses, 'clauses', associated_model: 'clauses', layout_type: 'ct_association_index',
                                   associated_model_name: 'Clause' do
            column :clause_id, header: 'Clause ID'
            column :clause_title, header: 'Clause Title'
            column :what_is_being_proposed
            column :clause_type_name, header: 'Clause Type'
            column :stakeholder_impact, header: 'Stakeholder Impact'
            column :keywords, header: 'Keywords'
          end
          tab :blog_posts, 'blog_posts', associated_model: 'blog_posts', layout_type: 'ct_association_index',
                                         associated_model_name: 'BlogPost', allow_create_action: -> { false } do
            column :id
            column :title
            column :blog_category_name, header: 'Category'
            column :status, field_type: :badge, badge_class: Catalyst::Admin::BlogPost::STATUS_TAG_COLORS
            column :published_at, field_type: :date, format: '%d %b, %Y'
          end
        end

        new page_title: 'Add Consultation', page_description: 'Enter all details to add Consultation' do
          section 'Details' do
            form_field :title, input_type: :string
            form_field :title_hindi, input_type: :string
            form_field :title_odia, input_type: :string
            form_field :title_marathi, input_type: :string
            form_field :title_kannada, input_type: :string
            form_field :theme_ids, input_type: :multi_select, helper_method: :select_options_for_theme, label: 'Themes'
            form_field :visibility, input_type: :single_select, display_if: ->(_) { !::Current.user&.role?('organisation_employee') },
                                    html_attrs: { 'data-action': 'change->fields#show',
                                                  'data-ct-visible-id': 'organisation_id',
                                                  'data-ct-toggle-value': 'private_consultation' }
            form_field :organisation_id, input_type: :single_select, helper_method: :select_options_for_organisation,
                                         display_if: ->(_) { !::Current.user&.role?('organisation_employee') },
                                         html_attrs: { 'data-fields-target': 'ctVisible', 'data-ct-depends-on': 'visibility' },
                                         label: 'Organisation'
            form_field :private_response, input_type: :switch
            form_field :is_satisfaction_rating_optional, input_type: :switch, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :show_satisfaction_rating, input_type: :switch, label: 'Show Satisfaction Rating Question?',
                                                  helper_text: 'Enable this option to show the satisfaction rating section on the consultation form.'
            form_field :show_discuss_section, input_type: :switch, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :consultation_feedback_email, input_type: :string
            form_field :consultation_logo, input_type: :single_file_upload, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :consultation_pdf, input_type: :single_file_upload, label: 'Consultation PDF'
            form_field :officer_name, input_type: :string, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :officer_designation, input_type: :string, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :department_id, input_type: :single_select, helper_method: :select_options_for_department
            form_field :url, input_type: :string
            alert_box header: 'Time Zone Notice', type: :info,
                      body: 'Times are displayed and stored in India Standard Time (IST, UTC+5:30).'
            form_field :response_deadline, input_type: :datetime, timezone: 'Asia/Kolkata'
            form_field :review_type, input_type: :single_select, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :question_flow, input_type: :single_select
            form_field :segment_ids, input_type: :multi_select, helper_method: :select_options_for_segment,
                                     display_if: ->(_) { ::Current.user&.role?('super_admin') }, label: 'Segments'
            form_field :area_of_impact_ids, input_type: :multi_select,
                                            helper_method: :select_options_for_area_of_impact, label: 'Area of Impact'
            form_field :blog_post_ids, input_type: :multi_select,
                                       helper_method: :select_options_for_blog_post, label: 'Associated Blogs', placeholder: 'Select blogs'
          end
          section 'Summary' do
            form_field :english_summary, input_type: :rich_text
          end
        end

        edit page_title: 'Edit Consultation', page_description: 'Enter all details to edit Consultation' do
          section 'Details' do
            form_field :title, input_type: :string
            form_field :title_hindi, input_type: :string
            form_field :title_odia, input_type: :string
            form_field :title_marathi, input_type: :string
            form_field :title_kannada, input_type: :string
            form_field :theme_ids, input_type: :multi_select, helper_method: :select_options_for_theme, label: 'Themes'
            form_field :visibility, input_type: :single_select, display_if: ->(_) { !::Current.user&.role?('organisation_employee') },
                                    html_attrs: { 'data-action': 'change->fields#show',
                                                  'data-ct-visible-id': 'organisation_id',
                                                  'data-ct-toggle-value': 'private_consultation' }
            form_field :organisation_id, input_type: :single_select, helper_method: :select_options_for_organisation,
                                         display_if: ->(_) { !::Current.user&.role?('organisation_employee') },
                                         html_attrs: { 'data-fields-target': 'ctVisible', 'data-ct-depends-on': 'visibility' },
                                         label: 'Organisation'
            form_field :private_response, input_type: :switch
            form_field :is_satisfaction_rating_optional, input_type: :switch, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :show_satisfaction_rating, input_type: :switch, label: 'Show Satisfaction Rating Question?',
                                                  helper_text: 'Enable this option to show the satisfaction rating section on the consultation form.'
            form_field :show_discuss_section, input_type: :switch, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :consultation_feedback_email, input_type: :string
            form_field :consultation_logo, input_type: :single_file_upload, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :consultation_pdf, input_type: :single_file_upload, label: 'Consultation PDF'
            form_field :officer_name, input_type: :string, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :officer_designation, input_type: :string, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :department_id, input_type: :single_select, helper_method: :select_options_for_department
            form_field :url, input_type: :string
            alert_box header: 'Time Zone Notice', type: :info,
                      body: 'Times are displayed and stored in India Standard Time (IST, UTC+5:30).'
            form_field :response_deadline, input_type: :datetime, timezone: 'Asia/Kolkata'
            form_field :review_type, input_type: :single_select, display_if: ->(_) { !::Current.user&.role?('organisation_employee') }
            form_field :question_flow, input_type: :single_select
            form_field :segment_ids, input_type: :multi_select, helper_method: :select_options_for_segment,
                                     display_if: ->(_) { ::Current.user&.role?('super_admin') }, label: 'Segments'
            form_field :area_of_impact_ids, input_type: :multi_select,
                                            helper_method: :select_options_for_area_of_impact, label: 'Area of Impact'
            form_field :blog_post_ids, input_type: :multi_select,
                                       helper_method: :select_options_for_blog_post, label: 'Associated Blogs', placeholder: 'Select blogs'
          end
          section 'Summary' do
            form_field :ai_summary, input_type: :rich_text
            form_field :english_summary, input_type: :rich_text
            form_field :hindi_summary, input_type: :rich_text
            form_field :odia_summary, input_type: :rich_text
            form_field :marathi_summary, input_type: :rich_text
            form_field :kannada_summary, input_type: :rich_text
          end

          section 'AI Response Summaries', display_if: ->(record) { record.english_response_summary.present? } do
            form_field :english_response_summary, input_type: :rich_text, label: 'English'
            form_field :hindi_response_summary, input_type: :rich_text, label: 'Hindi'
            form_field :odia_response_summary, input_type: :rich_text, label: 'Odia'
            form_field :marathi_response_summary, input_type: :rich_text, label: 'Marathi'
            form_field :kannada_response_summary, input_type: :rich_text, label: 'Kannada'
          end

          section 'Thank You Message', display_if: ->(_) { !::Current.user&.role?('organisation_employee') } do
            form_field :response_submission_message, input_type: :rich_text
          end

          section 'Timeline' do
            form_field :feedback_submitted_at, input_type: :datetime, label: 'Feedback Submitted At',
                                               timezone: 'Asia/Kolkata',
                                               helper_text: 'Auto-filled when the feedback report emails are sent on expiry. Can be edited if needed.'
            form_field :acknowledged_at, input_type: :datetime, label: 'Acknowledged At', timezone: 'Asia/Kolkata'
            form_field :policy_released_at, input_type: :datetime, label: 'Policy Released At', timezone: 'Asia/Kolkata'
          end
        end
      end
    end
  end
end
