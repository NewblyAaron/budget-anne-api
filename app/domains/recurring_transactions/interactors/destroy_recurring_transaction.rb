# frozen_string_literal: true

module RecurringTransactions
  class DestroyRecurringTransaction
    include Interactor

    def call
      recurring = context.recurring_transaction
      user = context.user

      membership = user.memberships.find_by(group_id: recurring.group_id)
      is_owner = membership&.role == "owner"
      is_creator = recurring.user_id == user.id

      unless is_owner || is_creator
        context.fail!(
          error: "You are not authorized to delete this recurring transaction",
          code: :forbidden
        )
      end

      ApplicationRecord.transaction do
        if recurring.destroy
          context.message = "Recurring transaction successfully deleted."
        else
          context.fail!(error: recurring.errors.full_messages.to_sentence)
        end
      end
    end
  end
end
