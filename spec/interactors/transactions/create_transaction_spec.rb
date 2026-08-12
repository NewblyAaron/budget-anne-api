# frozen_string_literal: true

require "rails_helper"

RSpec.describe Transactions::CreateTransaction, type: :interactor do
  describe ".call" do
    let(:group) { create(:group) }
    let(:user) { create(:user) }
    let(:account) { create(:account, group: group, balance: 1000.00) }
    let(:valid_params) do
      {
        amount: 150.00,
        transaction_type: "expense",
        account_id: account.id,
        date: Date.today,
        note: "Dinner"
      }
    end

    context "with valid parameters" do
      it "succeeds" do
        context = described_class.call(group: group, user: user, params: valid_params)
        expect(context).to be_a_success
        expect(context.transaction).to be_persisted
        expect(context.transaction.amount).to eq(150.00)
      end

      it "creates a transaction" do
        expect {
          described_class.call(group: group, user: user, params: valid_params)
        }.to change(Transactions::Transaction, :count).by(1)
      end

      it "updates the account balance" do
        expect {
          described_class.call(group: group, user: user, params: valid_params)
        }.to change { account.reload.balance }.by(-150.00)
      end
    end

    context "with invalid parameters" do
      let(:invalid_params) { valid_params.merge(amount: -5.00) }

      it "fails" do
        context = described_class.call(group: group, user: user, params: invalid_params)
        expect(context).to be_a_failure
        expect(context.error).to include("Amount must be greater than 0")
      end

      it "does not create a transaction" do
        expect {
          described_class.call(group: group, user: user, params: invalid_params)
        }.not_to change(Transactions::Transaction, :count)
      end
    end
  end
end
