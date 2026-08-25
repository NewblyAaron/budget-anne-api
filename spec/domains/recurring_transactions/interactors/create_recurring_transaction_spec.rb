# frozen_string_literal: true

require "rails_helper"

RSpec.describe RecurringTransactions::CreateRecurringTransaction do
  describe ".call" do
    let(:group) { create(:group) }
    let(:user) { create(:user) }
    let(:account) { create(:account, group: group) }

    context "with valid parameters" do
      let(:params) do
        {
          name: "Rent Payment",
          amount: 1200.00,
          transaction_type: "expense",
          frequency: "monthly",
          start_date: Date.current,
          account_id: account.id,
          auto_logged: true
        }
      end

      it "creates a recurring transaction and defaults next_due_date to start_date" do
        result = described_class.call(group: group, user: user, params: params)
        expect(result.success?).to be(true)
        expect(result.recurring_transaction).to be_persisted
        expect(result.recurring_transaction.next_due_date).to eq(Date.current)
      end
    end

    context "with invalid parameters" do
      let(:params) do
        {
          name: "",
          amount: -100
        }
      end

      it "fails and returns validation errors" do
        result = described_class.call(group: group, user: user, params: params)
        expect(result.failure?).to be(true)
        expect(result.error).to be_present
        expect(result.details).to be_present
      end
    end
  end
end
