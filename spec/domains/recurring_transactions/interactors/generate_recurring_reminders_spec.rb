# frozen_string_literal: true

require "rails_helper"

RSpec.describe RecurringTransactions::GenerateRecurringReminders do
  describe ".call" do
    let(:group) { create(:group) }
    let(:owner) { create(:user) }
    let(:member) { create(:user) }
    let!(:owner_membership) { create(:membership, group: group, user: owner, role: "owner") }
    let!(:member_membership) { create(:membership, group: group, user: member, role: "member") }

    let!(:reminder_due_soon) do
      create(:recurring_transaction,
        group: group,
        user: member,
        amount: 80.00,
        name: "Electric Bill",
        next_due_date: Date.current + 2.days,
        auto_logged: false
      )
    end

    let!(:reminder_far_away) do
      create(:recurring_transaction,
        group: group,
        user: member,
        amount: 80.00,
        name: "Gym",
        next_due_date: Date.current + 10.days,
        auto_logged: false
      )
    end

    let!(:auto_logged_item) do
      create(:recurring_transaction,
        group: group,
        user: member,
        next_due_date: Date.current + 1.day,
        auto_logged: true
      )
    end

    it "creates notifications for all group members for upcoming reminder-based transactions" do
      result = described_class.call
      expect(result.created_count).to eq(2) # 1 recurring transaction * 2 group members

      owner_notifs = Notifications::Notification.where(user_id: owner.id, recurring_transaction_id: reminder_due_soon.id)
      member_notifs = Notifications::Notification.where(user_id: member.id, recurring_transaction_id: reminder_due_soon.id)

      expect(owner_notifs.count).to eq(1)
      expect(member_notifs.count).to eq(1)
    end

    it "does not duplicate notifications if one already exists for that due date" do
      described_class.call
      expect { described_class.call }.not_to change(Notifications::Notification, :count)
    end
  end
end
