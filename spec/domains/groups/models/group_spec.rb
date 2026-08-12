require "rails_helper"

RSpec.describe Groups::Group, type: :model do
  describe "validations" do
    it "validates presence of name" do
      expect(described_class.new).to validate_presence_of(:name)
    end

    it "validates presence of currency" do
      expect(described_class.new).to validate_presence_of(:currency)
    end

    it "validates that currency is PHP" do
      group = build(:group, currency: "USD")
      expect(group).not_to be_valid
      expect(group.errors[:currency]).to include("is not included in the list")

      group.currency = "PHP"
      expect(group).to be_valid
    end
  end

  describe "associations" do
    it "has many memberships dependent on destroy" do
      expect(described_class.new).to have_many(:memberships).dependent(:destroy)
    end

    it "has many users through memberships" do
      expect(described_class.new).to have_many(:users).through(:memberships)
    end

    it "has many categories" do
      expect(described_class.new).to have_many(:categories).dependent(:destroy)
    end

    it "has many accounts" do
      expect(described_class.new).to have_many(:accounts).dependent(:destroy)
    end
  end
end
