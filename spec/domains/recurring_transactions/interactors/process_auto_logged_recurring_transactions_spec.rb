# frozen_string_literal: true

require "rails_helper"

RSpec.describe RecurringTransactions::ProcessAutoLoggedRecurringTransactions do
  describe ".call" do
    let(:group) { create(:group) }
    let(:user) { create(:user) }
    let(:account) { create(:account, group: group, balance: 1000.00) }

    let!(:due_auto) do
      create(:recurring_transaction,
        group: group,
        user: user,
        account: account,
        amount: 100.00,
        frequency: "monthly",
        next_due_date: Date.current - 1.day,
        auto_logged: true
      )
    end

    let!(:not_due_auto) do
      create(:recurring_transaction,
        group: group,
        user: user,
        account: account,
        amount: 50.00,
        frequency: "monthly",
        next_due_date: Date.current + 5.days,
        auto_logged: true
      )
    end

    let!(:reminder_based) do
      create(:recurring_transaction,
        group: group,
        user: user,
        account: account,
        amount: 200.00,
        frequency: "monthly",
        next_due_date: Date.current - 1.day,
        auto_logged: false
      )
    end

    it "processes auto_logged recurring transactions due today or earlier" do
      initial_next_date = due_auto.next_due_date
      result = described_class.call
      expect(result.processed_count).to be >= 1
      expect(due_auto.reload.next_due_date).to be > Date.current
      expect(Transactions::Transaction.where(account_id: account.id, date: initial_next_date).count).to eq(1)
      expect(not_due_auto.reload.next_due_date).to eq(Date.current + 5.days)
      expect(reminder_based.reload.next_due_date).to eq(Date.current - 1.day)
    end

    context "when creating transaction fails" do
      it "breaks loop gracefully on failure" do
        allow(Transactions::CreateTransaction).to receive(:call).and_return(
          double(success?: false)
        )

        result = described_class.call
        expect(result.processed_count).to eq(0)
      end
    end
  end
end
