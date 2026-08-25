# frozen_string_literal: true

module Notifications
  class Notification < ApplicationRecord
    self.table_name = "notifications"

    belongs_to :group, class_name: "Groups::Group"
    belongs_to :user, class_name: "Auth::User"
    belongs_to :recurring_transaction, class_name: "RecurringTransactions::RecurringTransaction", optional: true

    validates :title, presence: true
    validates :message, presence: true

    scope :unread, -> { where(read_at: nil) }
    scope :read, -> { where.not(read_at: nil) }

    def mark_as_read!
      update!(read_at: Time.current)
    end
  end
end
