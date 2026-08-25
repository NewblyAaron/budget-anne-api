# frozen_string_literal: true

FactoryBot.define do
  factory :recurring_transaction, class: "RecurringTransactions::RecurringTransaction" do
    group
    user
    account { association :account, group: group }
    name { "Monthly Netflix Subscription" }
    amount { 15.99 }
    transaction_type { "expense" }
    frequency { "monthly" }
    start_date { Date.current }
    next_due_date { Date.current }
    auto_logged { false }
    note { "Netflix bill" }
  end
end
