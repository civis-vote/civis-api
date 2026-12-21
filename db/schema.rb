# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_17_100000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "btree_gist"
  enable_extension "citext"
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pgcrypto"
  enable_extension "uuid-ossp"

  create_table "action_text_rich_texts", force: :cascade do |t|
    t.string "name", null: false
    t.text "body"
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", precision: nil, null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", precision: nil, null: false
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "api_keys", force: :cascade do |t|
    t.string "access_token"
    t.bigint "user_id", null: false
    t.datetime "expires_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_api_keys_on_user_id"
  end

  create_table "api_tokens", force: :cascade do |t|
    t.string "token"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "token_type", default: 0, null: false
    t.datetime "expires_at"
    t.string "name"
    t.index ["user_id"], name: "index_api_tokens_on_user_id"
  end

  create_table "blog_categories", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "icon_name"
    t.string "hex_code"
  end

  create_table "blog_posts", force: :cascade do |t|
    t.string "title", null: false
    t.citext "slug"
    t.text "description"
    t.integer "status", default: 0, null: false
    t.datetime "published_at"
    t.datetime "archived_at"
    t.bigint "blog_category_id"
    t.bigint "created_by_id"
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "consultation_id"
    t.index ["blog_category_id"], name: "index_blog_posts_on_blog_category_id"
    t.index ["consultation_id"], name: "index_blog_posts_on_consultation_id"
    t.index ["created_by_id"], name: "index_blog_posts_on_created_by_id"
    t.index ["slug"], name: "index_blog_posts_on_slug", unique: true
    t.index ["updated_by_id"], name: "index_blog_posts_on_updated_by_id"
  end

  create_table "case_studies", force: :cascade do |t|
    t.string "name"
    t.string "ministry_name"
    t.integer "no_of_citizens"
    t.string "url"
    t.integer "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "case_study_type"
    t.bigint "theme_id"
    t.index ["theme_id"], name: "index_case_studies_on_theme_id"
  end

  create_table "clause_feedbacks", force: :cascade do |t|
    t.bigint "clause_id", null: false
    t.bigint "consultation_response_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["clause_id"], name: "index_clause_feedbacks_on_clause_id"
    t.index ["consultation_response_id"], name: "index_clause_feedbacks_on_consultation_response_id"
  end

  create_table "clauses", force: :cascade do |t|
    t.string "clause_id", null: false
    t.string "clause_title", null: false
    t.string "stakeholder_impact"
    t.string "keywords"
    t.bigint "consultation_id", null: false
    t.bigint "clause_type_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "what_is_being_proposed"
    t.index ["clause_type_id"], name: "index_clauses_on_clause_type_id"
    t.index ["consultation_id"], name: "index_clauses_on_consultation_id"
  end

  create_table "cm_geo_ip_locations", force: :cascade do |t|
    t.string "locale_code", null: false
    t.string "continent_code"
    t.string "continent_name"
    t.string "country_iso_code"
    t.string "country_name"
    t.boolean "is_in_european_union"
    t.index ["country_iso_code"], name: "index_cm_geo_ip_locations_on_country_iso_code"
    t.index ["locale_code"], name: "index_cm_geo_ip_locations_on_locale_code"
  end

  create_table "cm_geo_ip_networks", force: :cascade do |t|
    t.cidr "network", null: false
    t.bigint "cm_geo_ip_location_id"
    t.integer "registered_country_geoname_id"
    t.integer "represented_country_geoname_id"
    t.boolean "is_anonymous_proxy"
    t.boolean "is_satellite_provider"
    t.boolean "is_anycast"
    t.index ["cm_geo_ip_location_id"], name: "index_cm_geo_ip_networks_on_cm_geo_ip_location_id"
    t.index ["network"], name: "index_cm_geo_ip_networks_on_network", using: :gist
  end

  create_table "cm_page_builder_rails_page_components", force: :cascade do |t|
    t.string "uuid", null: false
    t.bigint "page_id", null: false
    t.string "content"
    t.integer "position"
    t.string "component_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["page_id"], name: "index_cm_page_builder_rails_page_components_on_page_id"
  end

  create_table "cm_page_builder_rails_pages", force: :cascade do |t|
    t.string "container_type", null: false
    t.bigint "container_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["container_type", "container_id"], name: "container_composite_index"
  end

  create_table "constant_maps", force: :cascade do |t|
    t.bigint "constant_id", null: false
    t.string "mappable_type"
    t.bigint "mappable_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["constant_id"], name: "index_constant_maps_on_constant_id"
    t.index ["mappable_type", "mappable_id"], name: "index_constant_maps_on_mappable"
  end

  create_table "constants", force: :cascade do |t|
    t.string "name"
    t.integer "constant_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "parent_id"
  end

  create_table "consultation_hindi_summaries", force: :cascade do |t|
    t.bigint "consultation_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["consultation_id"], name: "index_consultation_hindi_summaries_on_consultation_id"
  end

  create_table "consultation_kannada_summaries", force: :cascade do |t|
    t.bigint "consultation_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["consultation_id"], name: "index_consultation_kannada_summaries_on_consultation_id"
  end

  create_table "consultation_marathi_summaries", force: :cascade do |t|
    t.bigint "consultation_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["consultation_id"], name: "index_consultation_marathi_summaries_on_consultation_id"
  end

  create_table "consultation_odia_summaries", force: :cascade do |t|
    t.bigint "consultation_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["consultation_id"], name: "index_consultation_odia_summaries_on_consultation_id"
  end

  create_table "consultation_response_votes", force: :cascade do |t|
    t.bigint "consultation_response_id", null: false
    t.integer "vote_direction"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["consultation_response_id", "user_id"], name: "consultation_response_id_and_user_id_index", unique: true
    t.index ["consultation_response_id"], name: "index_consultation_response_votes_on_consultation_response_id"
    t.index ["user_id"], name: "index_consultation_response_votes_on_user_id"
  end

  create_table "consultation_responses", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "consultation_id", null: false
    t.integer "satisfaction_rating"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "visibility", default: 1
    t.integer "template_id"
    t.float "points", default: 0.0
    t.integer "templates_count", default: 0
    t.integer "reading_time", default: 0
    t.integer "up_vote_count", default: 0, null: false
    t.integer "down_vote_count", default: 0, null: false
    t.jsonb "answers"
    t.datetime "deleted_at", precision: nil
    t.bigint "respondent_id"
    t.bigint "response_round_id"
    t.string "import_key"
    t.string "first_name"
    t.string "last_name"
    t.string "email"
    t.bigint "phone_number"
    t.date "responded_at"
    t.integer "source", default: 0
    t.integer "response_status", default: 0
    t.jsonb "meta"
    t.integer "subjective_answer_count"
    t.integer "objective_answer_count"
    t.bigint "organisation_id"
    t.jsonb "voice_responses", default: {}
    t.string "response_language"
    t.integer "transcription_status", default: 0, null: false
    t.jsonb "transcription_errors", default: [], null: false
    t.index ["consultation_id"], name: "index_consultation_responses_on_consultation_id"
    t.index ["deleted_at"], name: "index_consultation_responses_on_deleted_at"
    t.index ["organisation_id"], name: "index_consultation_responses_on_organisation_id"
    t.index ["respondent_id"], name: "index_consultation_responses_on_respondent_id"
    t.index ["response_round_id"], name: "index_consultation_responses_on_response_round_id"
    t.index ["response_status", "visibility"], name: "index_consultation_responses_on_response_status_and_visibility"
    t.index ["user_id"], name: "index_consultation_responses_on_user_id"
  end

  create_table "consultations", force: :cascade do |t|
    t.string "title", null: false
    t.string "url"
    t.bigint "department_id", null: false
    t.integer "status", default: 0
    t.integer "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "published_at", precision: nil
    t.integer "consultation_responses_count", default: 0
    t.boolean "is_featured", default: false
    t.uuid "response_token"
    t.integer "reading_time", default: 0
    t.string "consultation_feedback_email"
    t.integer "review_type", default: 0
    t.integer "visibility", default: 0
    t.integer "organisation_id"
    t.integer "private_response", default: 0
    t.datetime "deleted_at", precision: nil
    t.string "officer_name"
    t.string "officer_designation"
    t.string "title_hindi"
    t.string "title_odia"
    t.boolean "is_satisfaction_rating_optional", default: false, null: false
    t.string "feedback_email_message_id"
    t.datetime "feedback_email_delivered_at"
    t.datetime "feedback_email_opened_at"
    t.datetime "feedback_email_clicked_at"
    t.string "title_marathi"
    t.boolean "show_discuss_section", default: true, null: false
    t.boolean "show_satisfaction_rating", default: true
    t.integer "question_flow", default: 0
    t.string "title_kannada"
    t.datetime "response_deadline"
    t.datetime "feedback_submitted_at"
    t.datetime "acknowledged_at"
    t.datetime "policy_released_at"
    t.string "external_import_id"
    t.index ["deleted_at"], name: "index_consultations_on_deleted_at"
    t.index ["department_id"], name: "index_consultations_on_department_id"
    t.index ["external_import_id"], name: "index_consultations_on_external_import_id", unique: true, where: "((external_import_id IS NOT NULL) AND (deleted_at IS NULL))"
    t.index ["feedback_email_message_id"], name: "index_consultations_on_feedback_email_message_id"
  end

  create_table "ct_bot_artifacts", force: :cascade do |t|
    t.bigint "ct_bot_message_id", null: false
    t.integer "kind", null: false
    t.jsonb "payload", default: {}, null: false
    t.jsonb "response"
    t.datetime "closed_at"
    t.string "tool_call_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ct_bot_message_id"], name: "index_ct_bot_artifacts_on_ct_bot_message_id"
  end

  create_table "ct_bot_conversations", force: :cascade do |t|
    t.string "title"
    t.bigint "user_id", null: false
    t.decimal "total_cost_cents", precision: 20, scale: 8, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "ruby_llm_model_id"
    t.boolean "cancelled", default: false, null: false
    t.string "claim_token"
    t.datetime "claimed_until"
    t.index ["claimed_until"], name: "index_ct_bot_conversations_on_claimed_until", where: "(claim_token IS NOT NULL)"
    t.index ["created_at"], name: "index_ct_bot_conversations_on_created_at", order: :desc
    t.index ["ruby_llm_model_id"], name: "index_ct_bot_conversations_on_ruby_llm_model_id"
    t.index ["updated_at"], name: "index_ct_bot_conversations_on_updated_at", order: :desc
    t.index ["user_id"], name: "index_ct_bot_conversations_on_user_id"
  end

  create_table "ct_bot_messages", force: :cascade do |t|
    t.bigint "ct_bot_conversation_id", null: false
    t.string "role", null: false
    t.integer "status", default: 0, null: false
    t.boolean "read", default: true, null: false
    t.decimal "total_cost_cents", precision: 20, scale: 8, default: "0.0", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "cache_until_here", default: false, null: false
    t.string "cache_ttl"
    t.text "thinking_text"
    t.text "thinking_signature"
    t.jsonb "citations"
    t.jsonb "server_tool_calls"
    t.jsonb "raw_content"
    t.jsonb "raw_reasoning"
    t.string "phase"
    t.text "continuation"
    t.string "finish_reason"
    t.index ["created_at"], name: "index_ct_bot_messages_on_created_at", order: :desc
    t.index ["ct_bot_conversation_id"], name: "index_ct_bot_messages_on_ct_bot_conversation_id"
  end

  create_table "ct_bot_transcriptions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "ct_bot_conversation_id"
    t.bigint "ct_bot_message_id"
    t.string "request_id"
    t.integer "status", default: 0, null: false
    t.text "text"
    t.string "error_message"
    t.decimal "total_cost_cents", precision: 20, scale: 8, default: "0.0", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ct_bot_conversation_id"], name: "index_ct_bot_transcriptions_on_ct_bot_conversation_id"
    t.index ["ct_bot_message_id"], name: "index_ct_bot_transcriptions_on_ct_bot_message_id"
    t.index ["user_id"], name: "index_ct_bot_transcriptions_on_user_id"
  end

  create_table "ct_comments", force: :cascade do |t|
    t.string "commenter_type"
    t.bigint "commenter_id"
    t.string "commentable_type"
    t.bigint "commentable_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "created_by_name"
    t.citext "created_by_email"
    t.index ["commentable_type", "commentable_id"], name: "index_ct_comments_on_commentable"
    t.index ["commenter_type", "commenter_id"], name: "index_ct_comments_on_commenter"
  end

  create_table "ct_cron_job_logs", force: :cascade do |t|
    t.bigint "cron_job_id", null: false
    t.integer "status", default: 0, null: false
    t.text "execution_log"
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cron_job_id"], name: "index_ct_cron_job_logs_on_cron_job_id"
  end

  create_table "ct_cron_jobs", force: :cascade do |t|
    t.string "name", null: false
    t.string "command", null: false
    t.string "cron_string", null: false
    t.datetime "last_run_at"
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "notification_emails"
  end

  create_table "ct_email_logs", force: :cascade do |t|
    t.string "message_id"
    t.string "subject"
    t.text "to"
    t.text "cc"
    t.text "bcc"
    t.string "reply_to"
    t.string "from_email"
    t.string "from_name"
    t.integer "status", default: 0, null: false
    t.string "template_name"
    t.string "partial_file_path"
    t.string "in_reply_to"
    t.string "references"
    t.jsonb "delivery_method_options"
    t.jsonb "attachment_metadata"
    t.string "module_name"
    t.string "record_type"
    t.bigint "record_id"
    t.string "record_url"
    t.bigint "triggered_by_id"
    t.string "triggered_by_type"
    t.text "failure_reason"
    t.string "error_code"
    t.text "raw_error_response"
    t.datetime "failed_at"
    t.datetime "sent_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "email_purpose", default: "transactional", null: false
    t.index ["created_at"], name: "index_ct_email_logs_on_created_at"
    t.index ["email_purpose"], name: "index_ct_email_logs_on_email_purpose"
    t.index ["message_id"], name: "index_ct_email_logs_on_message_id"
    t.index ["module_name"], name: "index_ct_email_logs_on_module_name"
    t.index ["record_type", "record_id"], name: "index_ct_email_logs_on_record"
    t.index ["status"], name: "index_ct_email_logs_on_status"
    t.index ["triggered_by_id"], name: "index_ct_email_logs_on_triggered_by_id"
  end

  create_table "ct_email_unsubscriptions", force: :cascade do |t|
    t.citext "email", null: false
    t.string "email_purpose", default: "transactional", null: false
    t.integer "status", default: 0, null: false
    t.datetime "unsubscribed_at"
    t.datetime "resubscribed_at"
    t.bigint "resubscribed_by_id"
    t.bigint "ct_email_log_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email", "email_purpose"], name: "index_ct_email_unsubscriptions_on_email_and_email_purpose", unique: true
    t.index ["email_purpose"], name: "index_ct_email_unsubscriptions_on_email_purpose"
    t.index ["status"], name: "index_ct_email_unsubscriptions_on_status"
  end

  create_table "ct_file_exports", force: :cascade do |t|
    t.string "associated_model_name"
    t.string "exported_by_type", null: false
    t.bigint "exported_by_id", null: false
    t.datetime "expires_at"
    t.integer "status", default: 0
    t.jsonb "params", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "associated_model_id"
    t.string "action_name"
    t.string "url"
    t.integer "export_type", default: 0
    t.datetime "completed_at"
    t.jsonb "error_report", default: {}
    t.index ["exported_by_type", "exported_by_id"], name: "index_file_exports_on_exported_by"
  end

  create_table "ct_file_imports", force: :cascade do |t|
    t.string "associated_model_name"
    t.string "added_by_type", null: false
    t.bigint "added_by_id", null: false
    t.jsonb "error_report", default: {}
    t.datetime "completed_at"
    t.integer "status", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "associated_model_id"
    t.string "action_name"
    t.string "importer_class_name"
    t.integer "import_type"
    t.index ["added_by_type", "added_by_id"], name: "index_file_imports_on_added_by"
  end

  create_table "ct_form_drafts", force: :cascade do |t|
    t.string "owner_type", null: false
    t.bigint "owner_id", null: false
    t.string "form_id", null: false
    t.string "ar_model_name", null: false
    t.string "ar_action_name", null: false
    t.string "record_id", default: "new", null: false
    t.jsonb "data", default: {}
    t.jsonb "attachments", default: {}
    t.integer "step_index"
    t.datetime "expiry_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["form_id"], name: "index_ct_form_drafts_on_form_id", unique: true
    t.index ["owner_type", "owner_id"], name: "index_ct_form_drafts_on_owner"
  end

  create_table "ct_notifiables", force: :cascade do |t|
    t.string "notifiable_type", null: false
    t.bigint "notifiable_id", null: false
    t.integer "notification_type", default: 0, null: false
    t.string "value", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["notifiable_type", "notifiable_id"], name: "index_ct_notifiables_on_notifiable"
    t.index ["notification_type"], name: "index_ct_notifiables_on_notification_type"
  end

  create_table "ct_oauth_clients", force: :cascade do |t|
    t.string "client_id", null: false
    t.string "client_name"
    t.jsonb "redirect_uris", default: [], null: false
    t.datetime "metadata_fetched_at"
    t.datetime "metadata_expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id"], name: "index_ct_oauth_clients_on_client_id", unique: true
  end

  create_table "ct_oauth_grants", force: :cascade do |t|
    t.bigint "ct_oauth_client_id", null: false
    t.bigint "user_id", null: false
    t.string "code_digest", null: false
    t.string "redirect_uri", null: false
    t.string "code_challenge", null: false
    t.string "resource", null: false
    t.string "scope"
    t.datetime "expires_at", null: false
    t.datetime "used_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code_digest"], name: "index_ct_oauth_grants_on_code_digest", unique: true
    t.index ["ct_oauth_client_id"], name: "index_ct_oauth_grants_on_ct_oauth_client_id"
    t.index ["user_id"], name: "index_ct_oauth_grants_on_user_id"
  end

  create_table "ct_oauth_tokens", force: :cascade do |t|
    t.bigint "ct_oauth_client_id", null: false
    t.bigint "ct_oauth_grant_id", null: false
    t.bigint "user_id", null: false
    t.string "access_token_digest", null: false
    t.string "refresh_token_digest", null: false
    t.string "resource", null: false
    t.string "scope"
    t.datetime "access_expires_at", null: false
    t.datetime "refresh_expires_at", null: false
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["access_token_digest"], name: "index_ct_oauth_tokens_on_access_token_digest", unique: true
    t.index ["ct_oauth_client_id"], name: "index_ct_oauth_tokens_on_ct_oauth_client_id"
    t.index ["ct_oauth_grant_id"], name: "index_ct_oauth_tokens_on_ct_oauth_grant_id"
    t.index ["refresh_token_digest"], name: "index_ct_oauth_tokens_on_refresh_token_digest", unique: true
    t.index ["user_id"], name: "index_ct_oauth_tokens_on_user_id"
  end

  create_table "ct_page_views", force: :cascade do |t|
    t.string "owner_type", null: false
    t.bigint "owner_id", null: false
    t.citext "name", null: false
    t.string "ar_model_name", null: false
    t.string "associated_ar_model_name", default: "", null: false
    t.string "visible_columns", default: [], array: true
    t.string "hidden_columns", default: [], array: true
    t.boolean "is_default", default: false, null: false
    t.integer "view_type", default: 0
    t.integer "records_per_page", default: 20
    t.jsonb "filter_params", default: {}
    t.json "sort_params", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ar_model_name"], name: "index_ct_page_views_on_ar_model_name"
    t.index ["associated_ar_model_name"], name: "index_ct_page_views_on_associated_ar_model_name"
    t.index ["owner_type", "owner_id", "ar_model_name", "associated_ar_model_name"], name: "index_ct_page_views_on_unique_default", unique: true, where: "(is_default = true)"
    t.index ["owner_type", "owner_id"], name: "index_ct_page_views_on_owner"
  end

  create_table "ct_permissions", force: :cascade do |t|
    t.string "action_name"
    t.string "action_display_name"
    t.string "ar_model_name"
    t.string "scope_name"
    t.bigint "ct_role_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ar_model_name", "action_name", "ct_role_id"], name: "index_ct_permissions_on_model_action_role", unique: true
    t.index ["ct_role_id"], name: "index_ct_permissions_on_ct_role_id"
  end

  create_table "ct_platform_settings", force: :cascade do |t|
    t.string "name", null: false
    t.string "slug", null: false
    t.bigint "category_id"
    t.text "description"
    t.text "value"
    t.string "created_by_type"
    t.bigint "created_by_id"
    t.string "updated_by_type"
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_ct_platform_settings_on_category_id"
    t.index ["created_by_type", "created_by_id"], name: "index_ct_platform_settings_on_created_by"
    t.index ["slug"], name: "index_ct_platform_settings_on_slug"
    t.index ["updated_by_type", "updated_by_id"], name: "index_ct_platform_settings_on_updated_by"
  end

  create_table "ct_prompts", force: :cascade do |t|
    t.string "name", null: false
    t.citext "slug", null: false
    t.bigint "created_by_id"
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_ct_prompts_on_created_by_id"
    t.index ["name"], name: "index_ct_prompts_on_name", unique: true
    t.index ["slug"], name: "index_ct_prompts_on_slug", unique: true
    t.index ["updated_by_id"], name: "index_ct_prompts_on_updated_by_id"
  end

  create_table "ct_roles", force: :cascade do |t|
    t.string "name"
    t.string "default_redirect_path", default: "/cm_admin/users"
    t.string "string", default: "/cm_admin/users"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "created_by_id"
    t.bigint "updated_by_id"
    t.boolean "is_catalyst_ai_enabled", default: false, null: false
    t.index ["created_by_id"], name: "index_ct_roles_on_created_by_id"
    t.index ["updated_by_id"], name: "index_ct_roles_on_updated_by_id"
  end

  create_table "ct_roles_user_groups", id: false, force: :cascade do |t|
    t.bigint "ct_role_id", null: false
    t.bigint "ct_user_group_id", null: false
    t.index ["ct_role_id", "ct_user_group_id"], name: "index_ct_roles_user_groups_on_ct_role_id_and_ct_user_group_id", unique: true
    t.index ["ct_user_group_id", "ct_role_id"], name: "index_ct_roles_user_groups_on_ct_user_group_id_and_ct_role_id"
  end

  create_table "ct_support_ticket_employees", force: :cascade do |t|
    t.bigint "ct_support_ticket_id", null: false
    t.integer "employee_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ct_support_ticket_id"], name: "index_ct_support_ticket_employees_on_ct_support_ticket_id"
  end

  create_table "ct_support_tickets", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.bigint "created_by_id"
    t.string "created_by_name"
    t.citext "created_by_email"
    t.string "catalyst_version"
    t.string "browser_name"
    t.string "browser_version"
    t.bigint "ct_bridge_ticket_id"
    t.bigint "platform_ticket_id"
    t.bigint "catalyst_installation_id"
    t.integer "platform_status", default: 0
    t.integer "bridge_status", default: 0
    t.integer "priority", default: 0
    t.bigint "updated_by_id"
    t.string "updated_by_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_ct_support_tickets_on_created_by_id"
    t.index ["updated_by_id"], name: "index_ct_support_tickets_on_updated_by_id"
  end

  create_table "ct_user_groups", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_ct_user_groups_on_name", unique: true
  end

  create_table "ct_user_mentions", force: :cascade do |t|
    t.string "mentioned_type"
    t.bigint "mentioned_id"
    t.string "mentionable_type"
    t.bigint "mentionable_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["mentionable_type", "mentionable_id"], name: "index_ct_user_mentions_on_mentionable"
    t.index ["mentioned_type", "mentioned_id"], name: "index_ct_user_mentions_on_mentioned"
  end

  create_table "ct_webhook_events", force: :cascade do |t|
    t.integer "ct_service"
    t.integer "host_service"
    t.string "event_type", null: false
    t.integer "status", default: 0, null: false
    t.string "event_id"
    t.string "uuid", null: false
    t.text "error_message"
    t.datetime "processed_at"
    t.string "eventable_type"
    t.bigint "eventable_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "recipient_type"
    t.bigint "recipient_id"
    t.string "original_link"
    t.index ["created_at"], name: "index_ct_webhook_events_on_created_at"
    t.index ["ct_service", "event_id", "event_type"], name: "idx_on_ct_service_event_id_event_type_0ec8616dcf"
    t.index ["ct_service"], name: "index_ct_webhook_events_on_ct_service"
    t.index ["event_id"], name: "index_ct_webhook_events_on_event_id"
    t.index ["event_type"], name: "index_ct_webhook_events_on_event_type"
    t.index ["eventable_type", "eventable_id"], name: "index_ct_webhook_events_on_eventable"
    t.index ["host_service", "event_id", "event_type"], name: "idx_on_host_service_event_id_event_type_afd1c07be6"
    t.index ["host_service"], name: "index_ct_webhook_events_on_host_service"
    t.index ["recipient_type", "recipient_id"], name: "index_ct_webhook_events_on_recipient_type_and_recipient_id"
    t.index ["status"], name: "index_ct_webhook_events_on_status"
    t.index ["uuid"], name: "index_ct_webhook_events_on_uuid", unique: true
  end

  create_table "department_contacts", force: :cascade do |t|
    t.bigint "department_id", null: false
    t.string "name"
    t.string "email"
    t.string "designation"
    t.integer "contact_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["department_id"], name: "index_department_contacts_on_department_id"
  end

  create_table "departments", force: :cascade do |t|
    t.string "name"
    t.integer "level"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "is_approved", default: false
    t.integer "created_by_id"
    t.jsonb "meta"
    t.datetime "deleted_at", precision: nil
    t.integer "location_id", default: 0
    t.string "name_hindi"
    t.string "name_odia"
    t.string "name_marathi"
    t.string "name_kannada"
    t.bigint "body_type_id"
    t.integer "government_level"
    t.index ["body_type_id"], name: "index_departments_on_body_type_id"
    t.index ["deleted_at"], name: "index_departments_on_deleted_at"
    t.index ["government_level"], name: "index_departments_on_government_level"
  end

  create_table "devise_invitations", force: :cascade do |t|
    t.string "invitation_token"
    t.datetime "invitation_created_at"
    t.datetime "invitation_sent_at"
    t.datetime "invitation_accepted_at"
    t.datetime "superseded_at"
    t.string "superseded_reason"
    t.datetime "revoked_at"
    t.datetime "resource_created_at"
    t.json "invite_key", default: {}, null: false
    t.string "invite_key_digest", null: false
    t.string "invitable_type"
    t.bigint "invitable_id"
    t.string "invited_by_type"
    t.bigint "invited_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invitable_type", "invitable_id"], name: "index_devise_invitations_on_invitable"
    t.index ["invitable_type", "invite_key_digest"], name: "index_devise_invitations_on_type_and_invite_key"
    t.index ["invitation_token"], name: "index_devise_invitations_on_invitation_token", unique: true
    t.index ["invited_by_type", "invited_by_id"], name: "index_devise_invitations_on_invited_by"
  end

  create_table "game_actions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "action"
    t.bigint "point_event_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["point_event_id"], name: "index_game_actions_on_point_event_id"
    t.index ["user_id"], name: "index_game_actions_on_user_id"
  end

  create_table "glossary_word_consultation_mappings", force: :cascade do |t|
    t.integer "consultation_id"
    t.integer "glossary_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "locations", force: :cascade do |t|
    t.string "name"
    t.integer "parent_id"
    t.integer "location_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "is_international_city", default: false
    t.string "aliases", default: [], null: false, array: true
    t.index ["location_type"], name: "index_locations_on_location_type"
    t.index ["parent_id"], name: "index_locations_on_parent_id"
  end

  create_table "notification_settings", force: :cascade do |t|
    t.boolean "on_new_consultation"
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_notification_settings_on_user_id"
  end

  create_table "organisations", force: :cascade do |t|
    t.string "name"
    t.integer "created_by_id"
    t.integer "users_count", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active", default: true
    t.datetime "deleted_at", precision: nil
    t.string "official_url"
    t.integer "engagement_type"
    t.index ["deleted_at"], name: "index_organisations_on_deleted_at"
  end

  create_table "otp_requests", force: :cascade do |t|
    t.string "otp"
    t.datetime "expired_at"
    t.integer "status"
    t.datetime "verified_at"
    t.bigint "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "delivery_channel", default: 0, null: false
    t.citext "email"
    t.string "phone_number"
    t.index ["email"], name: "index_otp_requests_on_email"
    t.index ["phone_number"], name: "index_otp_requests_on_phone_number"
    t.index ["user_id"], name: "index_otp_requests_on_user_id"
  end

  create_table "point_events", force: :cascade do |t|
    t.bigint "point_scale_id", null: false
    t.bigint "user_id", null: false
    t.float "points"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["point_scale_id"], name: "index_point_events_on_point_scale_id"
    t.index ["user_id"], name: "index_point_events_on_user_id"
  end

  create_table "point_scales", force: :cascade do |t|
    t.integer "upper_limit"
    t.integer "action"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.float "points"
  end

  create_table "positions", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "profanities", force: :cascade do |t|
    t.string "profane_word"
    t.integer "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["profane_word"], name: "index_profanities_on_profane_word", unique: true
  end

  create_table "questions", force: :cascade do |t|
    t.integer "parent_id"
    t.string "question_text"
    t.integer "question_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at", precision: nil
    t.bigint "response_round_id"
    t.boolean "is_optional", default: false
    t.boolean "supports_other", default: false
    t.string "question_text_hindi"
    t.string "question_text_odia"
    t.text "question_text_marathi"
    t.integer "position"
    t.bigint "conditional_question_id"
    t.integer "selected_options_limit"
    t.boolean "has_choice_priority", default: false
    t.boolean "accept_voice_message", default: false
    t.text "question_text_kannada"
    t.index ["conditional_question_id"], name: "index_questions_on_conditional_question_id"
    t.index ["deleted_at"], name: "index_questions_on_deleted_at"
    t.index ["parent_id"], name: "index_questions_on_parent_id"
    t.index ["response_round_id"], name: "index_questions_on_response_round_id"
  end

  create_table "respondents", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "response_round_id"
    t.bigint "organisation_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["organisation_id"], name: "index_respondents_on_organisation_id"
    t.index ["response_round_id"], name: "index_respondents_on_response_round_id"
    t.index ["user_id"], name: "index_respondents_on_user_id"
  end

  create_table "response_option_breakdowns", force: :cascade do |t|
    t.bigint "response_question_summary_id", null: false
    t.integer "option_id", null: false
    t.string "option_text", null: false
    t.integer "selection_count", default: 0, null: false
    t.float "percentage", default: 0.0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["response_question_summary_id"], name: "idx_on_response_question_summary_id_f5a4ef0ddb"
  end

  create_table "response_question_summaries", force: :cascade do |t|
    t.bigint "response_summary_id", null: false
    t.integer "question_id", null: false
    t.string "question_text", null: false
    t.string "question_type", null: false
    t.boolean "is_optional", default: false, null: false
    t.integer "position"
    t.integer "total_responses", default: 0, null: false
    t.integer "text_response_count"
    t.integer "voice_response_count"
    t.integer "other_option_count"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["response_summary_id"], name: "index_response_question_summaries_on_response_summary_id"
  end

  create_table "response_rounds", force: :cascade do |t|
    t.bigint "consultation_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "round_number"
    t.index ["consultation_id"], name: "index_response_rounds_on_consultation_id"
  end

  create_table "response_summaries", force: :cascade do |t|
    t.bigint "consultation_id", null: false
    t.integer "total_responses", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["consultation_id"], name: "index_response_summaries_on_consultation_id"
  end

  create_table "ruby_llm_batches", force: :cascade do |t|
    t.string "provider_batch_id", null: false
    t.string "provider", null: false
    t.string "status", null: false
    t.string "raw_status"
    t.boolean "completed", default: false, null: false
    t.string "chat_type"
    t.string "batch_protocol"
    t.jsonb "chat_ids", default: []
    t.jsonb "request_counts"
    t.jsonb "reported_cost"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider", "provider_batch_id"], name: "index_ruby_llm_batches_on_provider_and_provider_batch_id", unique: true
    t.index ["status"], name: "index_ruby_llm_batches_on_status"
  end

  create_table "ruby_llm_chat_files", force: :cascade do |t|
    t.string "chat_type", null: false
    t.bigint "chat_id", null: false
    t.string "owner_type"
    t.bigint "owner_id"
    t.string "path", null: false
    t.string "content_type"
    t.bigint "byte_size"
    t.string "digest"
    t.text "text"
    t.string "read_digest"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chat_type", "chat_id", "path"], name: "index_ruby_llm_chat_files_on_chat_type_and_chat_id_and_path"
    t.index ["owner_type", "owner_id"], name: "index_ruby_llm_chat_files_on_owner_type_and_owner_id"
  end

  create_table "ruby_llm_mcp_credentials", force: :cascade do |t|
    t.string "owner_type"
    t.bigint "owner_id"
    t.string "key", null: false
    t.text "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_ruby_llm_mcp_credentials_on_key", unique: true
    t.index ["owner_type", "owner_id"], name: "index_ruby_llm_mcp_credentials_on_owner"
  end

  create_table "ruby_llm_models", force: :cascade do |t|
    t.string "model_id", null: false
    t.string "name", null: false
    t.string "provider", null: false
    t.string "family"
    t.datetime "model_created_at"
    t.integer "context_window"
    t.integer "max_output_tokens"
    t.date "knowledge_cutoff"
    t.datetime "unlisted_at"
    t.jsonb "modalities", default: {}
    t.jsonb "capabilities", default: []
    t.jsonb "pricing", default: {}
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["capabilities"], name: "index_ruby_llm_models_on_capabilities", using: :gin
    t.index ["family"], name: "index_ruby_llm_models_on_family"
    t.index ["modalities"], name: "index_ruby_llm_models_on_modalities", using: :gin
    t.index ["provider", "model_id"], name: "index_ruby_llm_models_on_provider_and_model_id", unique: true
    t.index ["provider"], name: "index_ruby_llm_models_on_provider"
  end

  create_table "ruby_llm_provider_files", force: :cascade do |t|
    t.string "blob_key", null: false
    t.string "provider", null: false
    t.string "account", null: false
    t.text "file_id", null: false
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blob_key", "provider", "account"], name: "index_ruby_llm_provider_files_uniqueness", unique: true
  end

  create_table "ruby_llm_queued_messages", force: :cascade do |t|
    t.string "chat_type", null: false
    t.bigint "chat_id", null: false
    t.string "sender_type"
    t.bigint "sender_id"
    t.text "content"
    t.boolean "steer", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chat_type", "chat_id"], name: "index_ruby_llm_queued_messages_on_chat_type_and_chat_id"
    t.index ["sender_type", "sender_id"], name: "index_ruby_llm_queued_messages_on_sender_type_and_sender_id"
  end

  create_table "ruby_llm_tool_calls", force: :cascade do |t|
    t.string "message_type", null: false
    t.bigint "message_id", null: false
    t.string "result_type"
    t.bigint "result_id"
    t.string "tool_call_id", null: false
    t.string "provider_call_id"
    t.string "namespace"
    t.string "name", null: false
    t.text "thought_signature"
    t.string "approval"
    t.boolean "remote", default: false, null: false
    t.datetime "claimed_until"
    t.jsonb "arguments", default: {}
    t.jsonb "mcp_state"
    t.jsonb "mcp_result"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["message_type", "message_id"], name: "index_ruby_llm_tool_calls_on_message_type_and_message_id"
    t.index ["name"], name: "index_ruby_llm_tool_calls_on_name"
    t.index ["result_type", "result_id"], name: "index_ruby_llm_tool_calls_on_result_type_and_result_id"
    t.index ["tool_call_id"], name: "index_ruby_llm_tool_calls_on_tool_call_id", unique: true
  end

  create_table "ruby_llm_usages", force: :cascade do |t|
    t.string "chat_type"
    t.bigint "chat_id"
    t.string "message_type"
    t.bigint "message_id"
    t.string "owner_type"
    t.bigint "owner_id"
    t.string "operation", null: false
    t.string "provider", null: false
    t.string "model", null: false
    t.string "status", null: false
    t.integer "input_tokens"
    t.integer "output_tokens"
    t.integer "cache_read_tokens"
    t.integer "cache_write_tokens"
    t.integer "thinking_tokens"
    t.integer "characters"
    t.decimal "audio_seconds", precision: 16, scale: 6
    t.integer "search_units"
    t.jsonb "server_tool_use"
    t.decimal "input_cost", precision: 16, scale: 10
    t.decimal "output_cost", precision: 16, scale: 10
    t.decimal "cache_read_cost", precision: 16, scale: 10
    t.decimal "cache_write_cost", precision: 16, scale: 10
    t.decimal "thinking_cost", precision: 16, scale: 10
    t.decimal "characters_cost", precision: 16, scale: 10
    t.decimal "audio_seconds_cost", precision: 16, scale: 10
    t.decimal "search_units_cost", precision: 16, scale: 10
    t.decimal "total_cost", precision: 16, scale: 10
    t.string "workflow_id"
    t.string "workflow_name"
    t.string "workflow_step_id"
    t.string "workflow_step_name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["chat_type", "chat_id"], name: "index_ruby_llm_usages_on_chat_type_and_chat_id"
    t.index ["message_type", "message_id"], name: "index_ruby_llm_usages_on_message_type_and_message_id"
    t.index ["owner_type", "owner_id"], name: "index_ruby_llm_usages_on_owner_type_and_owner_id"
    t.index ["status"], name: "index_ruby_llm_usages_on_status"
    t.index ["workflow_id"], name: "index_ruby_llm_usages_on_workflow_id"
    t.check_constraint "operation::text = ANY (ARRAY['chat'::character varying::text, 'embedding'::character varying::text, 'moderation'::character varying::text, 'image'::character varying::text, 'speech'::character varying::text, 'transcription'::character varying::text, 'ocr'::character varying::text, 'rerank'::character varying::text, 'judgment'::character varying::text, 'video'::character varying::text, 'research'::character varying::text, 'code_execution'::character varying::text])"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying::text, 'succeeded'::character varying::text, 'failed'::character varying::text, 'cancelled'::character varying::text])"
  end

  create_table "sessions", force: :cascade do |t|
    t.string "session_id", null: false
    t.text "data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["session_id"], name: "index_sessions_on_session_id", unique: true
    t.index ["updated_at"], name: "index_sessions_on_updated_at"
  end

  create_table "showcase_slides", force: :cascade do |t|
    t.string "title", null: false
    t.string "cta_url"
    t.string "video_url"
    t.string "cta_label"
    t.integer "status", default: 0, null: false
    t.integer "position"
    t.datetime "published_at"
    t.datetime "archived_at"
    t.bigint "created_by_id"
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_showcase_slides_on_created_by_id"
    t.index ["updated_by_id"], name: "index_showcase_slides_on_updated_by_id"
  end

  create_table "team_members", force: :cascade do |t|
    t.string "name"
    t.string "designation"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "linkedin_url"
    t.integer "member_type", default: 0, null: false
    t.integer "status", default: 1, null: false
    t.index ["member_type"], name: "index_team_members_on_member_type"
    t.index ["status"], name: "index_team_members_on_status"
  end

  create_table "theme_maps", force: :cascade do |t|
    t.bigint "theme_id", null: false
    t.string "mappable_type"
    t.bigint "mappable_id"
    t.bigint "created_by_id"
    t.bigint "updated_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_by_id"], name: "index_theme_maps_on_created_by_id"
    t.index ["mappable_type", "mappable_id"], name: "index_theme_maps_on_mappable"
    t.index ["theme_id", "mappable_type", "mappable_id"], name: "index_theme_maps_on_theme_and_mappable", unique: true
    t.index ["updated_by_id"], name: "index_theme_maps_on_updated_by_id"
  end

  create_table "themes", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "deleted_at", precision: nil
    t.string "icon_name"
    t.integer "status", default: 0, null: false
    t.index ["deleted_at"], name: "index_themes_on_deleted_at"
  end

  create_table "translations", force: :cascade do |t|
    t.string "scope"
    t.string "locale"
    t.string "key"
    t.text "value"
    t.text "interpolations"
    t.boolean "is_proc", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "user_counts", force: :cascade do |t|
    t.integer "user_id"
    t.integer "profanity_count"
    t.integer "short_response_count"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_user_counts_on_user_id", unique: true
  end

  create_table "user_preferences", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "preferable_type", null: false
    t.bigint "preferable_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["preferable_type", "preferable_id"], name: "index_user_preferences_on_preferable"
    t.index ["user_id", "preferable_type", "preferable_id"], name: "index_user_preferences_on_user_and_preferable", unique: true
    t.index ["user_id"], name: "index_user_preferences_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.citext "email"
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at", precision: nil
    t.datetime "remember_created_at", precision: nil
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at", precision: nil
    t.datetime "last_sign_in_at", precision: nil
    t.inet "current_sign_in_ip"
    t.inet "last_sign_in_ip"
    t.string "confirmation_token"
    t.datetime "confirmed_at", precision: nil
    t.datetime "confirmation_sent_at", precision: nil
    t.string "unconfirmed_email"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "first_name"
    t.string "last_name"
    t.integer "city_id"
    t.datetime "last_activity_at", precision: nil, default: -> { "(CURRENT_DATE)::timestamp without time zone" }
    t.jsonb "notification_settings", default: {"newsletter_subscription" => true, "notify_for_new_consultation" => true}
    t.integer "role", default: 0
    t.string "phone_number"
    t.string "provider"
    t.string "uid"
    t.float "points", default: 0.0
    t.integer "rank"
    t.integer "state_rank"
    t.integer "city_rank"
    t.integer "best_rank"
    t.integer "best_rank_type"
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }, null: false
    t.string "organization"
    t.string "callback_url"
    t.string "designation"
    t.bigint "organisation_id"
    t.integer "invitation_limit"
    t.integer "invitations_count", default: 0
    t.integer "referring_consultation_id"
    t.bigint "ct_role_id"
    t.string "current_ip"
    t.string "sign_up_ip"
    t.datetime "last_active_at"
    t.string "locale", default: "en"
    t.integer "status", default: 0, null: false
    t.datetime "phone_verified_at"
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["ct_role_id"], name: "index_users_on_ct_role_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["invitations_count"], name: "index_users_on_invitations_count"
    t.index ["organisation_id"], name: "index_users_on_organisation_id"
    t.index ["phone_number"], name: "index_users_on_phone_number", unique: true, where: "(phone_number IS NOT NULL)"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
  end

  create_table "versions", force: :cascade do |t|
    t.string "whodunnit"
    t.datetime "created_at"
    t.bigint "item_id", null: false
    t.string "item_type", null: false
    t.string "event", null: false
    t.text "object"
    t.text "object_changes"
    t.string "action_type"
    t.string "action_name"
    t.index ["action_name"], name: "index_versions_on_action_name"
    t.index ["action_type"], name: "index_versions_on_action_type"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  create_table "wordindices", force: :cascade do |t|
    t.string "word"
    t.string "description"
    t.integer "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["word"], name: "index_wordindices_on_word", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "api_keys", "users"
  add_foreign_key "api_tokens", "users"
  add_foreign_key "blog_posts", "blog_categories"
  add_foreign_key "blog_posts", "consultations"
  add_foreign_key "blog_posts", "users", column: "created_by_id"
  add_foreign_key "blog_posts", "users", column: "updated_by_id"
  add_foreign_key "case_studies", "themes"
  add_foreign_key "clause_feedbacks", "clauses"
  add_foreign_key "clause_feedbacks", "consultation_responses"
  add_foreign_key "clauses", "constants", column: "clause_type_id"
  add_foreign_key "clauses", "consultations"
  add_foreign_key "cm_geo_ip_networks", "cm_geo_ip_locations"
  add_foreign_key "cm_page_builder_rails_page_components", "cm_page_builder_rails_pages", column: "page_id"
  add_foreign_key "constant_maps", "constants"
  add_foreign_key "consultation_hindi_summaries", "consultations"
  add_foreign_key "consultation_kannada_summaries", "consultations"
  add_foreign_key "consultation_marathi_summaries", "consultations"
  add_foreign_key "consultation_odia_summaries", "consultations"
  add_foreign_key "consultation_response_votes", "consultation_responses"
  add_foreign_key "consultation_response_votes", "users"
  add_foreign_key "consultation_responses", "consultations"
  add_foreign_key "consultation_responses", "organisations"
  add_foreign_key "consultation_responses", "respondents"
  add_foreign_key "consultation_responses", "response_rounds"
  add_foreign_key "consultation_responses", "users"
  add_foreign_key "consultations", "departments"
  add_foreign_key "ct_bot_artifacts", "ct_bot_messages"
  add_foreign_key "ct_bot_conversations", "ruby_llm_models"
  add_foreign_key "ct_bot_conversations", "users"
  add_foreign_key "ct_bot_messages", "ct_bot_conversations"
  add_foreign_key "ct_bot_transcriptions", "ct_bot_conversations"
  add_foreign_key "ct_bot_transcriptions", "ct_bot_messages"
  add_foreign_key "ct_bot_transcriptions", "users"
  add_foreign_key "ct_cron_job_logs", "ct_cron_jobs", column: "cron_job_id"
  add_foreign_key "ct_email_logs", "users", column: "triggered_by_id"
  add_foreign_key "ct_oauth_grants", "ct_oauth_clients"
  add_foreign_key "ct_oauth_grants", "users", on_delete: :cascade
  add_foreign_key "ct_oauth_tokens", "ct_oauth_clients"
  add_foreign_key "ct_oauth_tokens", "ct_oauth_grants", on_delete: :cascade
  add_foreign_key "ct_oauth_tokens", "users", on_delete: :cascade
  add_foreign_key "ct_permissions", "ct_roles"
  add_foreign_key "ct_platform_settings", "constants", column: "category_id"
  add_foreign_key "ct_prompts", "users", column: "created_by_id"
  add_foreign_key "ct_prompts", "users", column: "updated_by_id"
  add_foreign_key "ct_roles", "users", column: "created_by_id"
  add_foreign_key "ct_roles", "users", column: "updated_by_id"
  add_foreign_key "ct_support_ticket_employees", "ct_support_tickets"
  add_foreign_key "ct_support_tickets", "users", column: "created_by_id"
  add_foreign_key "ct_support_tickets", "users", column: "updated_by_id"
  add_foreign_key "department_contacts", "departments"
  add_foreign_key "departments", "constants", column: "body_type_id", on_delete: :nullify
  add_foreign_key "game_actions", "point_events"
  add_foreign_key "game_actions", "users"
  add_foreign_key "notification_settings", "users"
  add_foreign_key "otp_requests", "users"
  add_foreign_key "point_events", "point_scales"
  add_foreign_key "point_events", "users"
  add_foreign_key "questions", "questions", column: "conditional_question_id"
  add_foreign_key "questions", "response_rounds"
  add_foreign_key "respondents", "organisations"
  add_foreign_key "respondents", "response_rounds"
  add_foreign_key "respondents", "users"
  add_foreign_key "response_option_breakdowns", "response_question_summaries"
  add_foreign_key "response_question_summaries", "response_summaries"
  add_foreign_key "response_rounds", "consultations"
  add_foreign_key "response_summaries", "consultations"
  add_foreign_key "showcase_slides", "users", column: "created_by_id"
  add_foreign_key "showcase_slides", "users", column: "updated_by_id"
  add_foreign_key "theme_maps", "themes"
  add_foreign_key "theme_maps", "users", column: "created_by_id"
  add_foreign_key "theme_maps", "users", column: "updated_by_id"
  add_foreign_key "user_preferences", "users"
  add_foreign_key "users", "ct_roles"
  add_foreign_key "users", "organisations"
end
