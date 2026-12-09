class CreateCtEmailUnsubscriptions < ActiveRecord::Migration[8.1]
  def change
    create_table :ct_email_unsubscriptions do |t|
      t.citext :email, null: false
      t.string :email_purpose, null: false, default: "transactional"
      t.integer :status, null: false, default: 0
      t.datetime :unsubscribed_at
      t.datetime :resubscribed_at
      t.bigint :resubscribed_by_id
      t.bigint :ct_email_log_id

      t.timestamps
    end

    add_index :ct_email_unsubscriptions, %i[email email_purpose], unique: true, name: :index_ct_email_unsubscriptions_on_email_and_email_purpose
    add_index :ct_email_unsubscriptions, :email_purpose
    add_index :ct_email_unsubscriptions, :status
  end
end
