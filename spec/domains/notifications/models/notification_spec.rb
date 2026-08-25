# frozen_string_literal: true

require "rails_helper"

RSpec.describe Notifications::Notification, type: :model do
  describe "associations" do
    it "belongs to a group" do
      expect(described_class.new).to belong_to(:group)
    end

    it "belongs to a user" do
      expect(described_class.new).to belong_to(:user)
    end

    it "belongs to a recurring_transaction (optional)" do
      expect(described_class.new).to belong_to(:recurring_transaction).optional
    end
  end

  describe "validations" do
    it "validates presence of title" do
      expect(described_class.new).to validate_presence_of(:title)
    end

    it "validates presence of message" do
      expect(described_class.new).to validate_presence_of(:message)
    end
  end

  describe "scopes and methods" do
    let!(:unread_notif) { create(:notification, read_at: nil) }
    let!(:read_notif) { create(:notification, read_at: Time.current) }

    it "filters unread and read notifications" do
      expect(described_class.unread).to include(unread_notif)
      expect(described_class.unread).not_to include(read_notif)

      expect(described_class.read).to include(read_notif)
      expect(described_class.read).not_to include(unread_notif)
    end

    it "marks notification as read" do
      expect(unread_notif.read_at).to be_nil
      unread_notif.mark_as_read!
      expect(unread_notif.reload.read_at).not_to be_nil
    end
  end
end
