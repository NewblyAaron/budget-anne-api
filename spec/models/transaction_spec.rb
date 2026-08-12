# frozen_string_literal: true

require "rails_helper"

RSpec.describe Transactions::Transaction, type: :model do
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
  end

  describe "validations" do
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

    it "validates presence of date" do
      expect(described_class.new).to validate_presence_of(:date)
    end

    it "validates presence of user_id" do
      expect(described_class.new).to validate_presence_of(:user_id)
    end

    it "validates presence of group_id" do
      expect(described_class.new).to validate_presence_of(:group_id)
    end

    context "when entities are in different groups" do
      let(:group) { create(:group) }
      let(:other_group) { create(:group) }
      let(:account) { create(:account, group: other_group) }
      let(:to_account) { create(:account, group: other_group) }
      let(:category) { create(:category, group: other_group) }
      let(:user) { create(:user) }

      it "is invalid if account group does not match transaction group" do
        tx = build(:transaction, group: group, account: account)
        expect(tx).not_to be_valid
        expect(tx.errors[:account]).to include("must belong to the same group")
      end

      it "is invalid if to_account group does not match transaction group" do
        tx = build(:transaction, group: group, transaction_type: "transfer", to_account: to_account)
        expect(tx).not_to be_valid
        expect(tx.errors[:to_account]).to include("must belong to the same group")
      end

      it "is invalid if category group does not match transaction group" do
        tx = build(:transaction, group: group, category: category)
        expect(tx).not_to be_valid
        expect(tx.errors[:category]).to include("must belong to the same group")
      end
    end

    context "when transaction type is transfer" do
      let(:group) { create(:group) }
      let(:account) { create(:account, group: group) }
      let(:to_account) { create(:account, group: group) }
      let(:category) { create(:category, group: group) }
      let(:user) { create(:user) }

      it "requires to_account" do
        tx = build(:transaction, group: group, transaction_type: "transfer", to_account: nil)
        expect(tx).not_to be_valid
        expect(tx.errors[:to_account]).to include("must be present for transfers")
      end

      it "cannot have the same source and destination account" do
        tx = build(:transaction, group: group, transaction_type: "transfer", account: account, to_account: account)
        expect(tx).not_to be_valid
        expect(tx.errors[:to_account]).to include("cannot be the same as the source account")
      end

      it "cannot have a category" do
        tx = build(:transaction, group: group, transaction_type: "transfer", to_account: to_account, category: category)
        expect(tx).not_to be_valid
        expect(tx.errors[:category]).to include("must be nil for transfers")
      end
    end

    context "when transaction type is expense or income" do
      let(:group) { create(:group) }
      let(:account) { create(:account, group: group) }
      let(:to_account) { create(:account, group: group) }

      it "cannot have to_account for expense" do
        tx = build(:transaction, group: group, transaction_type: "expense", to_account: to_account)
        expect(tx).not_to be_valid
        expect(tx.errors[:to_account]).to include("must be nil for non-transfer transactions")
      end

      it "cannot have to_account for income" do
        tx = build(:transaction, group: group, transaction_type: "income", to_account: to_account)
        expect(tx).not_to be_valid
        expect(tx.errors[:to_account]).to include("must be nil for non-transfer transactions")
      end
    end
  end

  describe "balance adjustments (callbacks)" do
    let(:group) { create(:group) }
    let(:account) { create(:account, group: group, balance: 1000.00) }
    let(:to_account) { create(:account, group: group, balance: 500.00) }
    let(:user) { create(:user) }

    context "when creating a transaction" do
      it "subtracts amount from account for expense" do
        create(:transaction, group: group, user: user, account: account, amount: 150.00, transaction_type: "expense")
        expect(account.reload.balance).to eq(850.00)
      end

      it "adds amount to account for income" do
        create(:transaction, group: group, user: user, account: account, amount: 200.00, transaction_type: "income")
        expect(account.reload.balance).to eq(1200.00)
      end

      it "subtracts from source and adds to destination for transfer" do
        create(:transaction, group: group, user: user, account: account, to_account: to_account, amount: 300.00, transaction_type: "transfer")
        expect(account.reload.balance).to eq(700.00)
        expect(to_account.reload.balance).to eq(800.00)
      end

      it "handles unhandled transaction types on create" do
        tx = build(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "invalid_type")
        initial_balance = account.balance
        tx.save!(validate: false)
        expect(account.reload.balance).to eq(initial_balance)
      end
    end

    context "when updating a transaction" do
      it "correctly adjusts balances when amount changes (expense)" do
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "expense")
        expect(account.reload.balance).to eq(900.00)
        tx.update!(amount: 150.00)
        expect(account.reload.balance).to eq(850.00)
      end

      it "correctly adjusts balances when account changes (expense)" do
        other_account = create(:account, group: group, balance: 1000.00)
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "expense")
        expect(account.reload.balance).to eq(900.00)

        tx.update!(account: other_account)
        expect(account.reload.balance).to eq(1000.00)
        expect(other_account.reload.balance).to eq(900.00)
      end

      it "correctly adjusts balances when type changes" do
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "expense")
        expect(account.reload.balance).to eq(900.00)

        tx.update!(transaction_type: "income")
        expect(account.reload.balance).to eq(1100.00)
      end

      it "correctly adjusts balances for transfer changes" do
        tx = create(:transaction, group: group, user: user, account: account, to_account: to_account, amount: 100.00, transaction_type: "transfer")
        expect(account.reload.balance).to eq(900.00)
        expect(to_account.reload.balance).to eq(600.00)

        # change amount and destination
        other_to_account = create(:account, group: group, balance: 200.00)
        tx.update!(amount: 150.00, to_account: other_to_account)

        expect(account.reload.balance).to eq(850.00)
        expect(to_account.reload.balance).to eq(500.00)
        expect(other_to_account.reload.balance).to eq(350.00)
      end

      it "correctly adjusts balances when amount changes (income)" do
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "income")
        expect(account.reload.balance).to eq(1100.00)
        tx.update!(amount: 150.00)
        expect(account.reload.balance).to eq(1150.00)
      end

      it "handles missing old_account_id on update" do
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "expense")
        allow(tx).to receive(:saved_changes).and_return({ "account_id" => [ nil, account.id ] })
        expect { tx.send(:adjust_balances_on_update) }.not_to raise_error
      end

      it "handles unhandled old transaction types on update" do
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "expense")
        tx.update_columns(transaction_type: "invalid_type")
        tx.reload
        tx.update!(transaction_type: "expense", amount: 150.00)
        expect(account.reload.balance).to eq(750.00)
      end

      it "handles unhandled new transaction types on update" do
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "expense")
        tx.transaction_type = "invalid_type"
        tx.save!(validate: false)
        expect(account.reload.balance).to eq(1000.00)
      end
    end

    context "when destroying a transaction" do
      it "reverses expense effect" do
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "expense")
        expect(account.reload.balance).to eq(900.00)
        tx.destroy!
        expect(account.reload.balance).to eq(1000.00)
      end

      it "reverses income effect" do
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "income")
        expect(account.reload.balance).to eq(1100.00)
        tx.destroy!
        expect(account.reload.balance).to eq(1000.00)
      end

      it "reverses transfer effect" do
        tx = create(:transaction, group: group, user: user, account: account, to_account: to_account, amount: 100.00, transaction_type: "transfer")
        expect(account.reload.balance).to eq(900.00)
        expect(to_account.reload.balance).to eq(600.00)
        tx.destroy!
        expect(account.reload.balance).to eq(1000.00)
        expect(to_account.reload.balance).to eq(500.00)
      end

      it "handles unhandled transaction types on destroy" do
        tx = create(:transaction, group: group, user: user, account: account, amount: 100.00, transaction_type: "expense")
        tx.update_columns(transaction_type: "invalid_type")
        initial_balance = account.reload.balance
        tx.destroy!
        expect(account.reload.balance).to eq(initial_balance)
      end
    end
  end
end
