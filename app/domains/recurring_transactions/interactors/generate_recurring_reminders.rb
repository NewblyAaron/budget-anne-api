# frozen_string_literal: true

module RecurringTransactions
  class GenerateRecurringReminders
    include Interactor

    def call
      target_date = Date.current + 3.days
      reminders = RecurringTransaction.where(auto_logged: false).where("next_due_date <= ?", target_date)
      created_count = 0

      reminders.find_each do |recurring|
        recurring.group.memberships.find_each do |membership|
          exists = Notifications::Notification.exists?(
            user_id: membership.user_id,
            group_id: recurring.group_id,
            recurring_transaction_id: recurring.id,
            due_date: recurring.next_due_date
          )

          next if exists

          Notifications::Notification.create!(
            user_id: membership.user_id,
            group_id: recurring.group_id,
            recurring_transaction_id: recurring.id,
            due_date: recurring.next_due_date,
            title: "Upcoming Recurring Payment: #{recurring.name}",
            message: "Your recurring payment for #{recurring.name} of #{recurring.amount} is due on #{recurring.next_due_date}."
          )
          created_count += 1
        end
      end

      context.created_count = created_count
    end
  end
end
