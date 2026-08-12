# frozen_string_literal: true

require "rails_helper"

RSpec.describe Accounts::Account, type: :model do
  describe "associations" do
    it "belongs to a group" do
      expect(described_class.new).to belong_to(:group)
    end
  end

  describe "validations" do
    it "validates presence of name" do
      expect(described_class.new).to validate_presence_of(:name)
    end

    it "validates presence of account_type" do
      expect(described_class.new).to validate_presence_of(:account_type)
    end

    it "validates presence of balance" do
      expect(described_class.new).to validate_presence_of(:balance)
    end

    it "validates inclusion of account_type in ACCOUNT_TYPES" do
      expect(described_class.new).to validate_inclusion_of(:account_type).in_array(%w[wallet bank_account credit_card])
    end

    it "validates numericality of balance within Postgres decimal limits" do
      expect(described_class.new).to validate_numericality_of(:balance)
        .is_greater_than_or_equal_to(-99_999_999.99)
        .is_less_than_or_equal_to(99_999_999.99)
    end
  end

  describe "defaults" do
    it "sets a default balance of 0.0" do
      account = described_class.new
      expect(account.balance).to eq(0.0)
    end
  end

  describe "callbacks" do
    it "normalizes account_type before validation" do
      account = build(:account, account_type: "  Wallet  ")
      account.validate
      expect(account.account_type).to eq("wallet")
    end
  end

  describe "scopes" do
    let!(:group) { create(:group) }
    let!(:wallet_account) { create(:account, account_type: "wallet", group: group) }
    let!(:bank_account) { create(:account, account_type: "bank_account", group: group) }
    let!(:credit_card) { create(:account, account_type: "credit_card", group: group) }

    describe ".wallet" do
      it "returns only wallet accounts" do
        expect(described_class.wallet).to contain_exactly(wallet_account)
      end
    end

    describe ".bank_account" do
      it "returns only bank accounts" do
        expect(described_class.bank_account).to contain_exactly(bank_account)
      end
    end

    describe ".credit_card" do
      it "returns only credit card accounts" do
        expect(described_class.credit_card).to contain_exactly(credit_card)
      end
    end
  end
end
