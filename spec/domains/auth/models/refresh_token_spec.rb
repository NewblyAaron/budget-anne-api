require "rails_helper"

RSpec.describe Auth::RefreshToken, type: :model do
  describe "validations" do
    it { should validate_presence_of(:jti) }
    it { should validate_presence_of(:expires_at) }

    describe "uniqueness of jti" do
      let(:user) { create(:user) }
      before { Auth::RefreshToken.create!(user: user, jti: "unique-jti", expires_at: 1.day.from_now) }

      it { should validate_uniqueness_of(:jti) }
    end
  end

  describe "associations" do
    it { should belong_to(:user) }
  end

  describe "scopes" do
    describe ".expired" do
      let(:user) { create(:user) }
      let!(:active_token) { Auth::RefreshToken.create!(user: user, jti: "active", expires_at: 1.hour.from_now) }
      let!(:expired_token) { Auth::RefreshToken.create!(user: user, jti: "expired", expires_at: 1.hour.ago) }

      it "returns only expired refresh tokens" do
        expect(described_class.expired).to contain_exactly(expired_token)
      end
    end
  end
end
