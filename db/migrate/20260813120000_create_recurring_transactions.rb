# frozen_string_literal: true

class CreateRecurringTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :recurring_transactions do |t|
      t.string :name, null: false
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.string :transaction_type, null: false, default: "expense"
      t.string :frequency, null: false
      t.date :start_date, null: false
      t.date :next_due_date, null: false
      t.boolean :auto_logged, null: false, default: false
      t.text :note
      t.references :category, null: true, foreign_key: { on_delete: :nullify }
      t.references :account, null: false, foreign_key: { on_delete: :cascade }
      t.references :to_account, null: true, foreign_key: { to_table: :accounts, on_delete: :cascade }
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :group, null: false, foreign_key: { on_delete: :cascade }

      t.timestamps
    end

    add_index :recurring_transactions, :transaction_type
    add_index :recurring_transactions, :frequency
    add_index :recurring_transactions, :next_due_date
    add_index :recurring_transactions, :auto_logged
  end
end
