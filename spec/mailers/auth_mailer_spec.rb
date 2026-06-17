require "rails_helper"

RSpec.describe AuthMailer, type: :mailer do
  describe "password_reset" do
    let(:user) { create(:user, email: "test@example.com", display_name: "Test User") }
    let(:token) { "secrettoken123" }
    let(:mail) { described_class.password_reset(user, token) }

    it "renders the headers" do
      expect(mail.subject).to eq("Reset your Budget Anne password")
      expect(mail.to).to eq([ "test@example.com" ])
      expect(mail.from).to eq([ "from@example.com" ])
    end

    it "renders the body" do
      expect(mail.body.encoded).to match("Hello Test User")
      expect(mail.body.encoded).to match("secrettoken123")
      expect(mail.body.encoded).to match("reset-password")
    end
  end
end
