# frozen_string_literal: true

module RecurringTransactions
  class LogRecurringTransaction
    include Interactor

    def call
      recurring = context.recurring_transaction
      user = context.user
      group = context.group
      params = context.params || {}

      log_amount = params[:amount].present? ? params[:amount] : recurring.amount
      log_date = params[:date].present? ? params[:date] : recurring.next_due_date

      log_note = if params[:note].present?
                   params[:note]
      elsif recurring.note.present?
                   recurring.note
      else
                   recurring.name
      end

      ApplicationRecord.transaction do
        tx_result = Transactions::CreateTransaction.call(
          group: group,
          user: user,
          params: {
            amount: log_amount,
            transaction_type: recurring.transaction_type,
            account_id: recurring.account_id,
            to_account_id: recurring.to_account_id,
            category_id: recurring.category_id,
            date: log_date,
            note: log_note
          }
        )

        unless tx_result.success?
          context.fail!(error: tx_result.error, details: tx_result.details)
        end

        recurring.advance_next_due_date!

        # Mark associated unread notifications for this due date as read
        recurring.notifications.unread.where("due_date <= ?", log_date).find_each(&:mark_as_read!)

        context.transaction = tx_result.transaction
        context.recurring_transaction = recurring
      end
    end
  end
end
