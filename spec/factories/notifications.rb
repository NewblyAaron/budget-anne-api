# frozen_string_literal: true

FactoryBot.define do
  factory :notification, class: "Notifications::Notification" do
    group
    user
    title { "Payment Reminder" }
    message { "Your bill is due soon" }
    due_date { Date.current }
  end
end
