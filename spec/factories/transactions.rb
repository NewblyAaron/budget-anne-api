# frozen_string_literal: true

FactoryBot.define do
  factory :transaction, class: "Transactions::Transaction" do
    group
    user
    account { association :account, group: group }
    amount { 100.00 }
    transaction_type { "expense" }
    date { Date.today }
    note { "Some test transaction" }
  end
end
