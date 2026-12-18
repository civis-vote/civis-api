class AddBodyTypeAndGovernmentLevelToDepartments < ActiveRecord::Migration[8.1]
  def change
    add_reference :departments, :body_type, null: true, foreign_key: { to_table: :constants, on_delete: :nullify }
    add_column :departments, :government_level, :integer
    add_index :departments, :government_level
  end
end
