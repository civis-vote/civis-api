# frozen_string_literal: true

class AddTrackableColumnsToThemeMaps < ActiveRecord::Migration[8.1]
  def change
    return if column_exists?(:theme_maps, :created_by_id) && column_exists?(:theme_maps, :updated_by_id)

    add_reference :theme_maps, :created_by, foreign_key: { to_table: :users }
    add_reference :theme_maps, :updated_by, foreign_key: { to_table: :users }
  end
end
