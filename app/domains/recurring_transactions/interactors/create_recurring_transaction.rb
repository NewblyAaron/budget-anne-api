# frozen_string_literal: true

module RecurringTransactions
  class CreateRecurringTransaction
    include Interactor

    def call
      ApplicationRecord.transaction do
        params = context.params.dup
        params[:next_due_date] ||= params[:start_date]

        recurring = context.group.recurring_transactions.new(params)
        recurring.user = context.user

        if recurring.save
          context.recurring_transaction = recurring
        else
          context.fail!(
            error: recurring.errors.full_messages.to_sentence,
            details: recurring.errors.messages
          )
        end
      end
    end
  end
end
