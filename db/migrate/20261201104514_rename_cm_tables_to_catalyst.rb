class RenameCmTablesToCatalyst < ActiveRecord::Migration[8.1]
  COLUMN_RENAMES = {
    cm_role_id: :ct_role_id,
    cm_support_ticket_id: :ct_support_ticket_id,
    cm_oauth_client_id: :ct_oauth_client_id,
    cm_oauth_grant_id: :ct_oauth_grant_id,
    cm_bridge_ticket_id: :ct_bridge_ticket_id,
    cm_service: :ct_service,
    cm_admin_version: :catalyst_version,
    cm_admin_installation_id: :catalyst_installation_id
  }.freeze

  # Bridge-side ids grow past integer range, so upgrading apps get them widened.
  TICKET_ID_COLUMNS = %i[ct_bridge_ticket_id platform_ticket_id catalyst_installation_id].freeze

  # The renames are written out one per line so `rails catalyst:install_migrations` can tell whether
  # this migration is still pending.
  def up
    rename_table :cm_comments, :ct_comments if rename?(:cm_comments, :ct_comments)
    rename_table :cm_cron_job_logs, :ct_cron_job_logs if rename?(:cm_cron_job_logs, :ct_cron_job_logs)
    rename_table :cm_cron_jobs, :ct_cron_jobs if rename?(:cm_cron_jobs, :ct_cron_jobs)
    rename_table :cm_email_logs, :ct_email_logs if rename?(:cm_email_logs, :ct_email_logs)
    rename_table :cm_index_preferences, :ct_index_preferences if rename?(:cm_index_preferences, :ct_index_preferences)
    rename_table :cm_notifiables, :ct_notifiables if rename?(:cm_notifiables, :ct_notifiables)
    rename_table :cm_oauth_clients, :ct_oauth_clients if rename?(:cm_oauth_clients, :ct_oauth_clients)
    rename_table :cm_oauth_grants, :ct_oauth_grants if rename?(:cm_oauth_grants, :ct_oauth_grants)
    rename_table :cm_oauth_tokens, :ct_oauth_tokens if rename?(:cm_oauth_tokens, :ct_oauth_tokens)
    rename_table :cm_permissions, :ct_permissions if rename?(:cm_permissions, :ct_permissions)
    rename_table :cm_platform_settings, :ct_platform_settings if rename?(:cm_platform_settings, :ct_platform_settings)
    rename_table :cm_prompts, :ct_prompts if rename?(:cm_prompts, :ct_prompts)
    rename_table :cm_roles, :ct_roles if rename?(:cm_roles, :ct_roles)
    rename_table :cm_roles_ct_user_groups, :ct_roles_user_groups if rename?(:cm_roles_ct_user_groups, :ct_roles_user_groups)
    rename_table :cm_support_ticket_employees, :ct_support_ticket_employees if rename?(:cm_support_ticket_employees, :ct_support_ticket_employees)
    rename_table :cm_support_tickets, :ct_support_tickets if rename?(:cm_support_tickets, :ct_support_tickets)
    rename_table :cm_user_mentions, :ct_user_mentions if rename?(:cm_user_mentions, :ct_user_mentions)
    rename_table :cm_webhook_events, :ct_webhook_events if rename?(:cm_webhook_events, :ct_webhook_events)

    connection.tables.each do |table|
      rename_columns(table)
      rename_indexes(table)
    end
    change_ticket_id_column_types(:bigint)
    backfill_class_names
    create_compatibility_views
  end

  def down
    drop_compatibility_views
    restore_class_names
    change_ticket_id_column_types(:integer)
    connection.tables.each do |table|
      rename_columns(table, direction: :down)
      rename_indexes(table, direction: :down)
    end
    renamed_tables.each { |old_table, new_table| rename_table new_table, old_table if rename?(new_table, old_table) }
  end

  private

  def renamed_tables
    {
      cm_comments: :ct_comments, cm_cron_job_logs: :ct_cron_job_logs, cm_cron_jobs: :ct_cron_jobs,
      cm_email_logs: :ct_email_logs, cm_index_preferences: :ct_index_preferences, cm_notifiables: :ct_notifiables,
      cm_oauth_clients: :ct_oauth_clients, cm_oauth_grants: :ct_oauth_grants, cm_oauth_tokens: :ct_oauth_tokens,
      cm_permissions: :ct_permissions, cm_platform_settings: :ct_platform_settings, cm_prompts: :ct_prompts,
      cm_roles: :ct_roles, cm_roles_ct_user_groups: :ct_roles_user_groups,
      cm_support_ticket_employees: :ct_support_ticket_employees, cm_support_tickets: :ct_support_tickets,
      cm_user_mentions: :ct_user_mentions, cm_webhook_events: :ct_webhook_events
    }
  end

  def rename?(old_table, new_table)
    table_exists?(old_table) && !table_exists?(new_table)
  end

  def rename_column?(table, old_column, new_column)
    table_exists?(table) && column_exists?(table, old_column) && !column_exists?(table, new_column)
  end

  def rename_columns(table, direction: :up)
    renames = (direction == :up) ? COLUMN_RENAMES : COLUMN_RENAMES.invert
    renames.each do |old_column, new_column|
      rename_column table, old_column, new_column if rename_column?(table, old_column, new_column)
    end
  end

  # Runs while the table and columns still carry their ct_ names in both directions, and
  # outside the compatibility views' lifetime: Postgres rejects ALTER TYPE on columns a view uses.
  # sql_type, not column_exists?'s type check: Postgres reports both int4 and int8 as :integer.
  def change_ticket_id_column_types(type)
    return unless table_exists?(:ct_support_tickets)

    TICKET_ID_COLUMNS.each do |column|
      column_type = columns(:ct_support_tickets).find { |c| c.name == column.to_s }
      next if column_type.nil? || column_type.sql_type == type.to_s

      change_column :ct_support_tickets, column, type
    end
  end

  # rename_table only renames indexes with Rails' default names; custom ones such as
  # index_cm_permissions_on_model_action_role keep the old table name otherwise.
  def rename_indexes(table, direction: :up)
    return unless table_exists?(table)

    connection.indexes(table).each do |index|
      new_name = index_name_renames(direction:).reduce(index.name) { |name, (old, new)| name.gsub(/(?<![a-z])#{old}(?![a-z])/, new) }
      new_name = shortened_index_name(new_name, index.columns) if new_name.bytesize > connection.max_index_name_size
      rename_index table, index.name, new_name if new_name != index.name && !connection.index_name_exists?(table, new_name)
    end
  end

  def shortened_index_name(name, columns)
    hashed_identifier = "_#{OpenSSL::Digest::SHA256.hexdigest(name).first(10)}"
    short_limit = connection.max_index_name_size - hashed_identifier.bytesize
    "idx_on_#{Array(columns).join("_")}".truncate_bytes(short_limit, omission: nil) + hashed_identifier
  end

  def index_name_renames(direction: :up)
    renames = renamed_tables.to_a + COLUMN_RENAMES.to_a
    renames = renames.map(&:reverse) if direction == :down
    renames.map { |old, new| [old.to_s, new.to_s] }.uniq.sort_by { |old, _| -old.length }
  end

  # Host apps keep this file after the engine removes Catalyst::Upgrade, so its constants are
  # checked before use.
  def backfill_class_names
    return unless defined?(Catalyst::Upgrade::ClassNameBackfill) && Catalyst::Upgrade::ClassNameBackfill.respond_to?(:run)

    Catalyst::Upgrade::ClassNameBackfill.run(connection)
  end

  def restore_class_names
    return unless defined?(Catalyst::Upgrade::ClassNameBackfill) && Catalyst::Upgrade::ClassNameBackfill.respond_to?(:run)
    return unless defined?(Catalyst::Upgrade::Names::MODELS)

    Catalyst::Upgrade::ClassNameBackfill.run(connection, Catalyst::Upgrade::Names::MODELS.invert)
  end

  def create_compatibility_views
    return unless defined?(Catalyst::Upgrade::CompatibilityViews) && Catalyst::Upgrade::CompatibilityViews.respond_to?(:create)

    Catalyst::Upgrade::CompatibilityViews.create(connection)
  end

  def drop_compatibility_views
    return unless defined?(Catalyst::Upgrade::CompatibilityViews) && Catalyst::Upgrade::CompatibilityViews.respond_to?(:drop)

    Catalyst::Upgrade::CompatibilityViews.drop(connection)
  end
end
