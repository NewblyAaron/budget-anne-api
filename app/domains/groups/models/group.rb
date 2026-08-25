module Groups
  class Group < ApplicationRecord
    self.table_name = "groups"

    SUPPORTED_CURRENCIES = %w[PHP].freeze

    has_many :memberships, class_name: "Groups::Membership", foreign_key: "group_id", dependent: :destroy
    has_many :users, through: :memberships, class_name: "Auth::User"
    has_many :categories, class_name: "Categories::Category", foreign_key: "group_id", dependent: :destroy
    has_many :accounts, class_name: "Accounts::Account", foreign_key: "group_id", dependent: :destroy
    has_many :transactions, class_name: "Transactions::Transaction", foreign_key: "group_id", dependent: :destroy
    has_many :recurring_transactions, class_name: "RecurringTransactions::RecurringTransaction", foreign_key: "group_id", dependent: :destroy
    has_many :notifications, class_name: "Notifications::Notification", foreign_key: "group_id", dependent: :destroy

    validates :name, presence: true
    validates :currency, presence: true, inclusion: { in: SUPPORTED_CURRENCIES }
  end
end
