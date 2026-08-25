# frozen_string_literal: true

class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.string :title, null: false
      t.text :message, null: false
      t.date :due_date
      t.datetime :read_at
      t.references :recurring_transaction, null: true, foreign_key: { on_delete: :cascade }
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :group, null: false, foreign_key: { on_delete: :cascade }

      t.timestamps
    end

    add_index :notifications, :read_at
  end
end
