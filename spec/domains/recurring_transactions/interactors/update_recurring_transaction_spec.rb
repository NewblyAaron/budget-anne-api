# frozen_string_literal: true

require "rails_helper"

RSpec.describe RecurringTransactions::UpdateRecurringTransaction do
  describe ".call" do
    let(:group) { create(:group) }
    let(:owner) { create(:user) }
    let(:member) { create(:user) }
    let(:other_user) { create(:user) }
    let!(:owner_membership) { create(:membership, group: group, user: owner, role: "owner") }
    let!(:member_membership) { create(:membership, group: group, user: member, role: "member") }

    let(:recurring) { create(:recurring_transaction, group: group, user: member) }

    context "when user is creator" do
      it "updates recurring transaction successfully" do
        result = described_class.call(recurring_transaction: recurring, user: member, params: { name: "Updated Name" })
        expect(result.success?).to be(true)
        expect(recurring.reload.name).to eq("Updated Name")
      end
    end

    context "when user is owner" do
      it "updates recurring transaction successfully" do
        result = described_class.call(recurring_transaction: recurring, user: owner, params: { name: "Owner Updated Name" })
        expect(result.success?).to be(true)
        expect(recurring.reload.name).to eq("Owner Updated Name")
      end
    end

    context "when user is neither owner nor creator" do
      it "fails with forbidden" do
        result = described_class.call(recurring_transaction: recurring, user: other_user, params: { name: "Fail" })
        expect(result.failure?).to be(true)
        expect(result.code).to eq(:forbidden)
      end
    end

    context "with invalid params" do
      it "fails with validation error" do
        result = described_class.call(recurring_transaction: recurring, user: member, params: { amount: -50 })
        expect(result.failure?).to be(true)
        expect(result.error).to be_present
      end
    end
  end
end
