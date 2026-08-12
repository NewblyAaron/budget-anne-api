# frozen_string_literal: true

module Transactions
  class UpdateTransaction
    include Interactor

    def call
      transaction = context.transaction
      user = context.user
      group = transaction.group

      membership = group.memberships.find_by(user: user)

      unless membership
        context.fail!(error: "You are not a member of this group.", code: :forbidden)
      end

      # Owner can edit any transaction, Member can only edit their own.
      unless membership.role == "owner" || transaction.user_id == user.id
        context.fail!(error: "You are not authorized to edit this transaction.", code: :forbidden)
      end

      ApplicationRecord.transaction do
        if transaction.update(context.params)
          context.transaction = transaction
        else
          context.fail!(
            error: transaction.errors.full_messages.to_sentence,
            details: transaction.errors.messages
          )
        end
      end
    end
  end
end
