class AddEmailPurposeToCtEmailLogs < ActiveRecord::Migration[8.1]
  def up
    return unless table_exists?(:ct_email_logs)
    return if column_exists?(:ct_email_logs, :email_purpose)

    add_column :ct_email_logs, :email_purpose, :string, null: false, default: "transactional"
    add_index :ct_email_logs, :email_purpose
  end

  def down
    return unless table_exists?(:ct_email_logs)

    remove_index :ct_email_logs, :email_purpose, if_exists: true
    remove_column :ct_email_logs, :email_purpose, if_exists: true
  end
end
