# frozen_string_literal: true

module RecurringTransactions
  class ProcessAutoLoggedRecurringTransactions
    include Interactor

    def call
      today = Date.current
      due_items = RecurringTransaction.where(auto_logged: true).where("next_due_date <= ?", today)
      processed_count = 0

      due_items.find_each do |recurring|
        ApplicationRecord.transaction do
          while recurring.next_due_date <= today
            current_due = recurring.next_due_date

            tx_result = Transactions::CreateTransaction.call(
              group: recurring.group,
              user: recurring.user,
              params: {
                amount: recurring.amount,
                transaction_type: recurring.transaction_type,
                account_id: recurring.account_id,
                to_account_id: recurring.to_account_id,
                category_id: recurring.category_id,
                date: current_due,
                note: recurring.note.presence || recurring.name
              }
            )

            if tx_result.success?
              recurring.advance_next_due_date!
              processed_count += 1
            else
              # Skip if invalid transaction (e.g. account deleted) to prevent infinite loop
              break
            end
          end
        end
      end

      context.processed_count = processed_count
    end
  end
end
