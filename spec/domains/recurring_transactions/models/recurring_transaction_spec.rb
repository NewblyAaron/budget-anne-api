# frozen_string_literal: true

require "rails_helper"

RSpec.describe RecurringTransactions::RecurringTransaction, type: :model do
  describe "associations" do
    it "belongs to a group" do
      expect(described_class.new).to belong_to(:group)
    end

    it "belongs to a user" do
      expect(described_class.new).to belong_to(:user)
    end

    it "belongs to an account" do
      expect(described_class.new).to belong_to(:account)
    end

    it "belongs to to_account (optional)" do
      expect(described_class.new).to belong_to(:to_account).class_name("Accounts::Account").optional
    end

    it "belongs to a category (optional)" do
      expect(described_class.new).to belong_to(:category).optional
    end

    it "has many notifications" do
      expect(described_class.new).to have_many(:notifications).dependent(:destroy)
    end
  end

  describe "validations" do
    it "validates presence of name" do
      expect(described_class.new).to validate_presence_of(:name)
    end

    it "validates presence of amount" do
      expect(described_class.new).to validate_presence_of(:amount)
    end

    it "validates numericality of amount > 0" do
      expect(described_class.new).to validate_numericality_of(:amount).is_greater_than(0)
    end

    it "validates presence of transaction_type" do
      expect(described_class.new).to validate_presence_of(:transaction_type)
    end

    it "validates inclusion of transaction_type" do
      expect(described_class.new).to validate_inclusion_of(:transaction_type).in_array(%w[expense income transfer])
    end

    it "validates presence of frequency" do
      expect(described_class.new).to validate_presence_of(:frequency)
    end

    it "validates inclusion of frequency" do
      expect(described_class.new).to validate_inclusion_of(:frequency).in_array(%w[daily weekly monthly yearly])
    end

    it "validates presence of start_date" do
      expect(described_class.new).to validate_presence_of(:start_date)
    end

    it "validates presence of next_due_date" do
      expect(described_class.new).to validate_presence_of(:next_due_date)
    end

    it "validates presence of user_id" do
      expect(described_class.new).to validate_presence_of(:user_id)
    end

    it "validates presence of group_id" do
      expect(described_class.new).to validate_presence_of(:group_id)
    end

    it "validates presence of account_id" do
      expect(described_class.new).to validate_presence_of(:account_id)
    end

    context "when entities belong to different groups" do
      let(:group) { create(:group) }
      let(:other_group) { create(:group) }
      let(:account) { create(:account, group: other_group) }
      let(:to_account) { create(:account, group: other_group) }
      let(:category) { create(:category, group: other_group) }

      it "is invalid if account group does not match" do
        rec = build(:recurring_transaction, group: group, account: account)
        expect(rec).not_to be_valid
        expect(rec.errors[:account]).to include("must belong to the same group")
      end

      it "is invalid if to_account group does not match" do
        rec = build(:recurring_transaction, group: group, transaction_type: "transfer", to_account: to_account)
        expect(rec).not_to be_valid
        expect(rec.errors[:to_account]).to include("must belong to the same group")
      end

      it "is invalid if category group does not match" do
        rec = build(:recurring_transaction, group: group, category: category)
        expect(rec).not_to be_valid
        expect(rec.errors[:category]).to include("must belong to the same group")
      end
    end

    context "when transaction type is transfer" do
      let(:group) { create(:group) }
      let(:account) { create(:account, group: group) }
      let(:to_account) { create(:account, group: group) }
      let(:category) { create(:category, group: group) }

      it "requires to_account" do
        rec = build(:recurring_transaction, group: group, transaction_type: "transfer", to_account: nil)
        expect(rec).not_to be_valid
        expect(rec.errors[:to_account]).to include("must be present for transfers")
      end

      it "cannot have same source and destination account" do
        rec = build(:recurring_transaction, group: group, transaction_type: "transfer", account: account, to_account: account)
        expect(rec).not_to be_valid
        expect(rec.errors[:to_account]).to include("cannot be the same as the source account")
      end

      it "cannot have a category" do
        rec = build(:recurring_transaction, group: group, transaction_type: "transfer", account: account, to_account: to_account, category: category)
        expect(rec).not_to be_valid
        expect(rec.errors[:category]).to include("must be nil for transfers")
      end
    end

    context "when transaction type is expense or income" do
      let(:group) { create(:group) }
      let(:to_account) { create(:account, group: group) }

      it "cannot have to_account for expense" do
        rec = build(:recurring_transaction, group: group, transaction_type: "expense", to_account: to_account)
        expect(rec).not_to be_valid
        expect(rec.errors[:to_account]).to include("must be nil for non-transfer transactions")
      end

      it "cannot have to_account for income" do
        rec = build(:recurring_transaction, group: group, transaction_type: "income", to_account: to_account)
        expect(rec).not_to be_valid
        expect(rec.errors[:to_account]).to include("must be nil for non-transfer transactions")
      end
    end
  end

  describe "frequency calculation methods" do
    let(:start) { Date.new(2026, 8, 1) }

    it "calculates next date for daily frequency" do
      rec = build(:recurring_transaction, frequency: "daily", next_due_date: start)
      expect(rec.calculate_next_date).to eq(start + 1.day)
    end

    it "calculates next date for weekly frequency" do
      rec = build(:recurring_transaction, frequency: "weekly", next_due_date: start)
      expect(rec.calculate_next_date).to eq(start + 1.week)
    end

    it "calculates next date for monthly frequency" do
      rec = build(:recurring_transaction, frequency: "monthly", next_due_date: start)
      expect(rec.calculate_next_date).to eq(start + 1.month)
    end

    it "calculates next date for yearly frequency" do
      rec = build(:recurring_transaction, frequency: "yearly", next_due_date: start)
      expect(rec.calculate_next_date).to eq(start + 1.year)
    end

    it "returns nil for invalid frequency" do
      rec = build(:recurring_transaction, frequency: "unknown", next_due_date: start)
      expect(rec.calculate_next_date).to be_nil
    end

    it "advances next_due_date!" do
      rec = create(:recurring_transaction, frequency: "monthly", next_due_date: start)
      rec.advance_next_due_date!
      expect(rec.reload.next_due_date).to eq(start + 1.month)
    end
  end
end
