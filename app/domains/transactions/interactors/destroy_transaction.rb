# frozen_string_literal: true

module Transactions
  class DestroyTransaction
    include Interactor

    def call
      transaction = context.transaction
      user = context.user
      group = transaction.group

      membership = group.memberships.find_by(user: user)

      unless membership
        context.fail!(error: "You are not a member of this group.", code: :forbidden)
      end

      # Owner can delete any transaction, Member can only delete their own.
      unless membership.role == "owner" || transaction.user_id == user.id
        context.fail!(error: "You are not authorized to delete this transaction.", code: :forbidden)
      end

      ApplicationRecord.transaction do
        transaction.destroy!
      end
    end
  end
end
