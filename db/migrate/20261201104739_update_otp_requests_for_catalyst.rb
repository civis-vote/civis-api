class UpdateOtpRequestsForCatalyst < ActiveRecord::Migration[8.1]
  def change
    enable_extension "citext" unless extension_enabled?("citext")
    add_column :otp_requests, :email, :citext unless column_exists?(:otp_requests, :email)
    add_index :otp_requests, :email unless index_exists?(:otp_requests, :email)
    change_column_null :otp_requests, :user_id, true
  end
end
