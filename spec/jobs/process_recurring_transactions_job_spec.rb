# frozen_string_literal: true

require "rails_helper"

RSpec.describe ProcessRecurringTransactionsJob, type: :job do
  it "calls ProcessAutoLoggedRecurringTransactions and GenerateRecurringReminders" do
    expect(RecurringTransactions::ProcessAutoLoggedRecurringTransactions).to receive(:call)
    expect(RecurringTransactions::GenerateRecurringReminders).to receive(:call)

    described_class.new.perform
  end
end
