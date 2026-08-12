# frozen_string_literal: true

module Transactions
  class Transaction < ApplicationRecord
    self.table_name = "transactions"

    TRANSACTION_TYPES = %w[expense income transfer].freeze

    belongs_to :group, class_name: "Groups::Group"
    belongs_to :user, class_name: "Auth::User"
    belongs_to :account, class_name: "Accounts::Account"
    belongs_to :to_account, class_name: "Accounts::Account", optional: true
    belongs_to :category, class_name: "Categories::Category", optional: true

    validates :amount, presence: true, numericality: { greater_than: 0 }
    validates :transaction_type, presence: true, inclusion: { in: TRANSACTION_TYPES }
    validates :date, presence: true
    validates :user_id, :group_id, presence: true

    validate :same_group_validation
    validate :transfer_requirements
    validate :expense_income_requirements

    after_create :adjust_balances_on_create
    after_update :adjust_balances_on_update
    after_destroy :adjust_balances_on_destroy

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

    def adjust_balances_on_create
      acc = Accounts::Account.find(account_id)
      case transaction_type
      when "expense"
        acc.update!(balance: acc.balance - amount)
      when "income"
        acc.update!(balance: acc.balance + amount)
      when "transfer"
        acc.update!(balance: acc.balance - amount)
        to_acc = Accounts::Account.find(to_account_id)
        to_acc.update!(balance: to_acc.balance + amount)
      end
    end

    def adjust_balances_on_update
      accounts_to_save = {}
      get_account = ->(id) { accounts_to_save[id] ||= Accounts::Account.find(id) }

      old_type = saved_changes["transaction_type"] ? saved_changes["transaction_type"].first : transaction_type
      old_amount = saved_changes["amount"] ? saved_changes["amount"].first : amount
      old_account_id = saved_changes["account_id"] ? saved_changes["account_id"].first : account_id
      old_to_account_id = saved_changes["to_account_id"] ? saved_changes["to_account_id"].first : to_account_id

      # 1. Reverse old transaction effect
      if old_account_id
        acc = get_account.call(old_account_id)
        case old_type
        when "expense", "transfer"
          acc.balance += old_amount
        when "income"
          acc.balance -= old_amount
        end
      end

      if old_to_account_id && old_type == "transfer"
        to_acc = get_account.call(old_to_account_id)
        to_acc.balance -= old_amount
      end

      # 2. Apply new transaction effect
      acc = get_account.call(account_id)
      case transaction_type
      when "expense"
        acc.balance -= amount
      when "income"
        acc.balance += amount
      when "transfer"
        acc.balance -= amount
        to_acc = get_account.call(to_account_id)
        to_acc.balance += amount
      end

      # 3. Save all modified accounts
      accounts_to_save.each_value(&:save!)
    end

    def adjust_balances_on_destroy
      acc = Accounts::Account.find(account_id)
      case transaction_type
      when "expense"
        acc.update!(balance: acc.balance + amount)
      when "income"
        acc.update!(balance: acc.balance - amount)
      when "transfer"
        acc.update!(balance: acc.balance + amount)
        to_acc = Accounts::Account.find(to_account_id)
        to_acc.update!(balance: to_acc.balance - amount)
      end
    end
  end
end
