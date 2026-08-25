# frozen_string_literal: true

module RecurringTransactions
  class RecurringTransaction < ApplicationRecord
    self.table_name = "recurring_transactions"

    TRANSACTION_TYPES = Transactions::Transaction::TRANSACTION_TYPES
    FREQUENCIES = %w[daily weekly monthly yearly].freeze

    belongs_to :group, class_name: "Groups::Group"
    belongs_to :user, class_name: "Auth::User"
    belongs_to :account, class_name: "Accounts::Account"
    belongs_to :to_account, class_name: "Accounts::Account", optional: true
    belongs_to :category, class_name: "Categories::Category", optional: true
    has_many :notifications, class_name: "Notifications::Notification", foreign_key: "recurring_transaction_id", dependent: :destroy

    validates :name, presence: true
    validates :amount, presence: true, numericality: { greater_than: 0 }
    validates :transaction_type, presence: true, inclusion: { in: TRANSACTION_TYPES }
    validates :frequency, presence: true, inclusion: { in: FREQUENCIES }
    validates :start_date, presence: true
    validates :next_due_date, presence: true
    validates :user_id, :group_id, :account_id, presence: true

    validate :same_group_validation
    validate :transfer_requirements
    validate :expense_income_requirements

    def calculate_next_date(from_date = next_due_date)
      case frequency
      when "daily"
        from_date + 1.day
      when "weekly"
        from_date + 1.week
      when "monthly"
        from_date + 1.month
      when "yearly"
        from_date + 1.year
      end
    end

    def advance_next_due_date!
      update!(next_due_date: calculate_next_date(next_due_date))
    end

    private

    def same_group_validation
      if account.present? && account.group_id != group_id
        errors.add(:account, "must belong to the same group")
      end

      if to_account.present? && to_account.group_id != group_id
        errors.add(:to_account, "must belong to the same group")
      end

      if category.present? && category.group_id != group_id
        errors.add(:category, "must belong to the same group")
      end
    end

    def transfer_requirements
      return unless transaction_type == "transfer"

      if to_account.blank?
        errors.add(:to_account, "must be present for transfers")
        return
      end

      if to_account_id == account_id
        errors.add(:to_account, "cannot be the same as the source account")
      end

      if category.present?
        errors.add(:category, "must be nil for transfers")
      end
    end

    def expense_income_requirements
      return if transaction_type == "transfer"

      if to_account.present?
        errors.add(:to_account, "must be nil for non-transfer transactions")
      end
    end
  end
end
