Rails.application.reloader.to_prepare do
  Catalyst.configure do |config|
    # Sets the default layout to be used for admin
    config.layout = 'admin'
    # config.authorized_roles = [:super_admin?]
    config.included_models = [Theme, Catalyst::Role, Catalyst::Permission, User, Wordindex, Profanity, CaseStudy,
                              ConsultationResponse, Department, Organisation, Consultation, GlossaryWordConsultationMapping,
                              ResponseRound, Question, Catalyst::FileImport, Catalyst::FileExport, Respondent, TeamMember, Clause, Constant,
                              Catalyst::PlatformSetting, Catalyst::ApiToken, ShowcaseSlide, Catalyst::Prompt, Catalyst::CronJob, Catalyst::CronJobLog,
                              BlogPost, BlogCategory, Location]

    config.project_name = Rails.configuration.x.project_settings.name
    config.enable_tracking = true
    config.otp_delivery_channel = :phone_or_email
    config.otp_delivery_provider = GupshupWhatsappDelivery.new

    config.sidebar = [
      {
        path: :ct_index_user_path
      },
      {
        path: :ct_index_consultation_path
      },
      {
        path: :ct_index_organisation_path
      },
      {
        path: :ct_index_department_path
      },
      {
        path: :ct_index_case_study_path
      },
      {
        display_name: 'Glossary',
        path: :ct_index_wordindex_path
      },
      {
        path: :ct_index_profanity_path
      },
      {
        display_name: 'User Responses',
        path: :ct_index_consultation_response_path
      },
      {
        display_name: 'Team Members',
        path: :ct_index_team_member_path
      },
      {
        display_name: 'Constants',
        path: :ct_index_constant_path
      },
      {
        display_name: 'Blog',
        icon_name: 'fas fa-newspaper',
        children: [
          {
            display_name: 'Posts',
            path: :ct_index_blog_post_path
          },
          {
            display_name: 'Categories',
            path: :ct_index_blog_category_path
          }
        ]
      },
      {
        display_name: 'API Tokens',
        path: :ct_index_api_token_path
      },
      {
        display_name: 'Settings',
        icon_name: 'fa-solid fa-gear',
        children: [
          {
            display_name: 'Roles',
            path: :ct_index_ct_role_path
          },
          {
            display_name: 'Locations',
            path: :ct_index_location_path
          },
          {
            display_name: 'Showcase Slides',
            path: :ct_index_showcase_slide_path
          },
          {
            display_name: 'Platform Settings',
            path: :ct_index_ct_platform_setting_path
          },
          {
            display_name: 'File Imports',
            path: :ct_index_ct_file_import_path
          },
          {
            display_name: 'File Exports',
            path: :ct_index_ct_file_export_path
          },
          {
            display_name: 'Cron Jobs',
            path: :ct_index_ct_cron_job_path
          },
          {
            display_name: 'Themes',
            path: :ct_index_theme_path
          }
        ]
      }
    ]
  end
end
