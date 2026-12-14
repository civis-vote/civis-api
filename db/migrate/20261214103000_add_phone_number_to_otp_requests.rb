class AddPhoneNumberToOtpRequests < ActiveRecord::Migration[8.1]
  def change
    add_column :otp_requests, :phone_number, :string unless column_exists?(:otp_requests, :phone_number)
    add_index :otp_requests, :phone_number unless index_exists?(:otp_requests, :phone_number)
  end
end
