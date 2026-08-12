require "rails_helper"

RSpec.describe Auth::User, type: :model do
  subject(:user) do
    build(
      :user,
      display_name: "John Doe",
      email: "JOHN.DOE@gmail.com",
      password: "password123",
      password_confirmation: "password123"
    )
  end

  describe "validations" do
    it { should have_secure_password }
    it { should validate_presence_of(:display_name) }
    it { should validate_presence_of(:email) }

    it "validates email format" do
      user.email = "invalid-email"
      expect(user).not_to be_valid
      user.email = "valid@example.com"
      expect(user).to be_valid
    end

    it "validates uniqueness of email" do
      create(:user, email: "john.doe@gmail.com")
      expect(user).not_to be_valid
    end

    it "validates password length" do
      user.password = "short"
      user.password_confirmation = "short"
      expect(user).not_to be_valid
    end
  end

  describe "associations" do
    it { should have_many(:refresh_tokens).dependent(:destroy) }
    it { should have_many(:memberships).dependent(:destroy) }
    it { should have_many(:groups).through(:memberships) }
  end

  describe "callbacks" do
    it "downcases email before validation" do
      user.valid?
      expect(user.email).to eq("john.doe@gmail.com")
    end
  end

  describe "password reset methods" do
    let(:saved_user) { create(:user) }

    describe "#generate_reset_token" do
      it "generates a secure token and sets reset_password_sent_at" do
        token = saved_user.generate_reset_token
        expect(token).to be_present
        expect(saved_user.reset_password_token).to eq(token)
        expect(saved_user.reset_password_sent_at).to be_within(1.second).of(Time.current)
      end

      it "returns nil if update fails" do
        allow(saved_user).to receive(:update).and_return(false)
        expect(saved_user.generate_reset_token).to be_nil
      end
    end

    describe "#generate_reset_token!" do
      it "generates a secure token and sets reset_password_sent_at" do
        token = saved_user.generate_reset_token!
        expect(token).to be_present
        expect(saved_user.reset_password_token).to eq(token)
        expect(saved_user.reset_password_sent_at).to be_within(1.second).of(Time.current)
      end
    end

    describe "#reset_token_valid?" do
      it "returns true if token is less than 2 hours old" do
        saved_user.generate_reset_token!
        expect(saved_user.reset_token_valid?).to be true
      end

      it "returns false if token is older than 2 hours" do
        saved_user.generate_reset_token!
        saved_user.update!(reset_password_sent_at: 2.hours.ago - 1.second)
        expect(saved_user.reset_token_valid?).to be false
      end

      it "returns false if token is not set" do
        expect(saved_user.reset_token_valid?).to be false
      end
    end

    describe "#clear_reset_token" do
      it "clears reset_password_token and reset_password_sent_at" do
        saved_user.generate_reset_token!
        expect(saved_user.clear_reset_token).to be true
        expect(saved_user.reset_password_token).to be_nil
        expect(saved_user.reset_password_sent_at).to be_nil
      end
    end

    describe "#clear_reset_token!" do
      it "clears reset_password_token and reset_password_sent_at" do
        saved_user.generate_reset_token!
        saved_user.clear_reset_token!
        expect(saved_user.reset_password_token).to be_nil
        expect(saved_user.reset_password_sent_at).to be_nil
      end
    end
  end
end
