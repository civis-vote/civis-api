# frozen_string_literal: true

class AddAliasesToLocations < ActiveRecord::Migration[8.1]
  def change
    add_column :locations, :aliases, :string, array: true, default: [], null: false
  end
end
