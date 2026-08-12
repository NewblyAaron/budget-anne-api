# frozen_string_literal: true

require "rails_helper"

RSpec.describe Transactions::UpdateTransaction, type: :interactor do
  describe ".call" do
    let(:group) { create(:group) }
    let(:owner) { create(:user) }
    let(:member) { create(:user) }
    let(:other_member) { create(:user) }
    let(:non_member) { create(:user) }

    let!(:owner_membership) { create(:membership, group: group, user: owner, role: "owner") }
    let!(:member_membership) { create(:membership, group: group, user: member, role: "member") }
    let!(:other_member_membership) { create(:membership, group: group, user: other_member, role: "member") }

    let(:account) { create(:account, group: group, balance: 1000.00) }
    let(:transaction) { create(:transaction, group: group, user: member, account: account, amount: 100.00, transaction_type: "expense") }

    context "when user is the owner of the group" do
      it "succeeds updating any transaction in the group" do
        context = described_class.call(transaction: transaction, user: owner, params: { amount: 150.00 })
        expect(context).to be_a_success
        expect(transaction.reload.amount).to eq(150.00)
      end
    end

    context "when user is a member of the group" do
      it "succeeds updating their own transaction" do
        context = described_class.call(transaction: transaction, user: member, params: { amount: 150.00 })
        expect(context).to be_a_success
        expect(transaction.reload.amount).to eq(150.00)
      end

      it "fails updating another user's transaction" do
        context = described_class.call(transaction: transaction, user: other_member, params: { amount: 150.00 })
        expect(context).to be_a_failure
        expect(context.error).to eq("You are not authorized to edit this transaction.")
        expect(context.code).to eq(:forbidden)
      end
    end

    context "when user is not a member of the group" do
      it "fails" do
        context = described_class.call(transaction: transaction, user: non_member, params: { amount: 150.00 })
        expect(context).to be_a_failure
        expect(context.error).to eq("You are not a member of this group.")
        expect(context.code).to eq(:forbidden)
      end
    end

    context "with invalid update parameters" do
      it "fails and returns validation errors" do
        context = described_class.call(transaction: transaction, user: member, params: { amount: -10.00 })
        expect(context).to be_a_failure
        expect(context.error).to include("Amount must be greater than 0")
      end
    end
  end
end
