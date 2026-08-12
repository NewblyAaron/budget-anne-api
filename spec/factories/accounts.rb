# frozen_string_literal: true

FactoryBot.define do
  factory :account, class: "Accounts::Account" do
    sequence(:name) { |n| "Account #{n}" }
    account_type { "wallet" }
    balance { 1000.00 }
    association :group
  end
end
