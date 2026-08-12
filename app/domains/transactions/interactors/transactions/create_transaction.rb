# frozen_string_literal: true

module Transactions
  class CreateTransaction
    include Interactor

    def call
      ApplicationRecord.transaction do
        transaction = context.group.transactions.new(context.params)
        transaction.user = context.user

        if transaction.save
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
