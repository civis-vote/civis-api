class UpdateTranslationScopeToCatalyst < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE translations
      SET scope = 'catalyst'
      WHERE scope = 'cm_admin'
    SQL
  end

  def down
    execute <<~SQL
      UPDATE translations
      SET scope = 'cm_admin'
      WHERE scope = 'catalyst'
    SQL
  end
end
