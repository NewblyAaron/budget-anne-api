# frozen_string_literal: true

require "rails_helper"

RSpec.describe RecurringTransactions::DestroyRecurringTransaction do
  describe ".call" do
    let(:group) { create(:group) }
    let(:owner) { create(:user) }
    let(:member) { create(:user) }
    let(:other_user) { create(:user) }
    let!(:owner_membership) { create(:membership, group: group, user: owner, role: "owner") }
    let!(:member_membership) { create(:membership, group: group, user: member, role: "member") }

    let!(:recurring) { create(:recurring_transaction, group: group, user: member) }

    context "when user is creator" do
      it "destroys recurring transaction" do
        result = described_class.call(recurring_transaction: recurring, user: member)
        expect(result.success?).to be(true)
        expect(RecurringTransactions::RecurringTransaction.exists?(recurring.id)).to be(false)
      end
    end

    context "when user is owner" do
      it "destroys recurring transaction" do
        result = described_class.call(recurring_transaction: recurring, user: owner)
        expect(result.success?).to be(true)
        expect(RecurringTransactions::RecurringTransaction.exists?(recurring.id)).to be(false)
      end
    end

    context "when user is unauthorized" do
      it "fails with forbidden" do
        result = described_class.call(recurring_transaction: recurring, user: other_user)
        expect(result.failure?).to be(true)
        expect(result.code).to eq(:forbidden)
      end
    end

    context "when destroy fails" do
      it "fails with error" do
        allow(recurring).to receive(:destroy).and_return(false)
        errors = double(full_messages: double(to_sentence: "Cannot delete"))
        allow(recurring).to receive(:errors).and_return(errors)

        result = described_class.call(recurring_transaction: recurring, user: owner)
        expect(result.failure?).to be(true)
        expect(result.error).to eq("Cannot delete")
      end
    end
  end
end
