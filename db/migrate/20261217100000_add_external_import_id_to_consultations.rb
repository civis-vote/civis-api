# frozen_string_literal: true

class AddExternalImportIdToConsultations < ActiveRecord::Migration[8.1]
  def change
    add_column :consultations, :external_import_id, :string
    add_index :consultations, :external_import_id, unique: true,
                                                   where: 'external_import_id IS NOT NULL AND deleted_at IS NULL'
  end
end
