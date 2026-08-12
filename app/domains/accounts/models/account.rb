# frozen_string_literal: true

module Accounts
  class Account < ApplicationRecord
    self.table_name = "accounts"

    ACCOUNT_TYPES = %w[wallet bank_account credit_card].freeze

    attribute :balance, :decimal, default: 0.0

    belongs_to :group, class_name: "Groups::Group"
    has_many :transactions, class_name: "Transactions::Transaction", foreign_key: "account_id", dependent: :destroy
    has_many :to_transactions, class_name: "Transactions::Transaction", foreign_key: "to_account_id", dependent: :destroy

    before_validation :normalize_account_type

    validates :name, :account_type, :balance, presence: true
    validates :account_type, inclusion: { in: ACCOUNT_TYPES }
    validates :balance, numericality: {
      greater_than_or_equal_to: -99_999_999.99,
      less_than_or_equal_to: 99_999_999.99
    }

    scope :wallet, -> { where(account_type: "wallet") }
    scope :bank_account, -> { where(account_type: "bank_account") }
    scope :credit_card, -> { where(account_type: "credit_card") }

    private

    def normalize_account_type
      self.account_type = account_type.to_s.downcase.strip if account_type.present?
    end
  end
end
