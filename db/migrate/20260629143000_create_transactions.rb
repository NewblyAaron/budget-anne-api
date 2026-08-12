# frozen_string_literal: true

class CreateTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :transactions do |t|
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.string :transaction_type, null: false
      t.references :category, null: true, foreign_key: { on_delete: :nullify }
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.references :to_account, null: true, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :group, null: false, foreign_key: { on_delete: :cascade }
      t.date :date, null: false
      t.text :note

      t.timestamps
    end

    add_index :transactions, :transaction_type
    add_index :transactions, :date
  end
end
