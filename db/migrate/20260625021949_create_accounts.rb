class CreateAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.string :name, null: false
      t.string :account_type, null: false
      t.decimal :balance, precision: 10, scale: 2, default: 0.0, null: false
      t.references :group, null: false, foreign_key: { on_delete: :cascade }

      t.timestamps
    end
  end
end
