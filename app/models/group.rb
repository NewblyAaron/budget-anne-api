# Represents a group of users who share financial accounts and categories.
class Group < ApplicationRecord
  SUPPORTED_CURRENCIES = %w[PHP].freeze

  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :categories, dependent: :destroy
  has_many :accounts, dependent: :destroy
  has_many :transactions, dependent: :destroy

  validates :name, presence: true
  validates :currency, presence: true, inclusion: { in: SUPPORTED_CURRENCIES }
end
