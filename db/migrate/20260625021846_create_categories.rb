class CreateCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :categories do |t|
      t.string :name, null: false
      t.references :group, null: false, foreign_key: { on_delete: :cascade }, index: false

      t.timestamps
    end

    add_index :categories, [ :group_id, :name ], unique: true
  end
end
