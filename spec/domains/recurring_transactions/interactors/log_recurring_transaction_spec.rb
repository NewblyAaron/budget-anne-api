# frozen_string_literal: true

require "rails_helper"

RSpec.describe RecurringTransactions::LogRecurringTransaction do
  describe ".call" do
    let(:group) { create(:group) }
    let(:user) { create(:user) }
    let(:account) { create(:account, group: group, balance: 500.00) }
    let(:start) { Date.current }

    let(:recurring) do
      create(:recurring_transaction,
        group: group,
        user: user,
        account: account,
        amount: 50.00,
        frequency: "monthly",
        next_due_date: start,
        auto_logged: false
      )
    end

    let!(:notif) do
      create(:notification,
        group: group,
        user: user,
        recurring_transaction: recurring,
        due_date: start,
        read_at: nil
      )
    end

    context "with default parameters" do
      it "creates ledger transaction, advances next_due_date, and marks notification as read" do
        result = described_class.call(recurring_transaction: recurring, user: user, group: group)
        expect(result.success?).to be(true)
        expect(result.transaction.amount).to eq(50.00)
        expect(result.transaction.date).to eq(start)
        expect(account.reload.balance).to eq(450.00)
        expect(recurring.reload.next_due_date).to eq(start + 1.month)
        expect(notif.reload.read_at).not_to be_nil
      end
    end

    context "with custom overriding parameters" do
      it "logs transaction with custom amount, date, and note" do
        custom_date = Date.tomorrow
        result = described_class.call(
          recurring_transaction: recurring,
          user: user,
          group: group,
          params: { amount: 65.00, date: custom_date, note: "Custom Electric Bill" }
        )
        expect(result.success?).to be(true)
        expect(result.transaction.amount).to eq(65.00)
        expect(result.transaction.date).to eq(custom_date)
        expect(result.transaction.note).to eq("Custom Electric Bill")
        expect(account.reload.balance).to eq(435.00)
      end

      it "uses recurring.note when params[:note] is blank" do
        recurring.update!(note: "Default Recurring Note")
        result = described_class.call(
          recurring_transaction: recurring,
          user: user,
          group: group,
          params: {}
        )
        expect(result.success?).to be(true)
        expect(result.transaction.note).to eq("Default Recurring Note")
      end

      it "falls back to recurring name when note and params[:note] are blank" do
        recurring.update_columns(note: nil)
        result = described_class.call(
          recurring_transaction: recurring,
          user: user,
          group: group,
          params: {}
        )
        expect(result.success?).to be(true)
        expect(result.transaction.note).to eq(recurring.name)
      end
    end

    context "when transaction creation fails" do
      it "fails and returns error" do
        allow(Transactions::CreateTransaction).to receive(:call).and_return(
          double(success?: false, error: "Account error", details: {})
        )

        result = described_class.call(recurring_transaction: recurring, user: user, group: group)
        expect(result.failure?).to be(true)
        expect(result.error).to eq("Account error")
      end
    end
  end
end
