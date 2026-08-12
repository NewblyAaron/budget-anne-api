# frozen_string_literal: true

module Accounts
  class UpdateAccount
    include Interactor

    def call
      ApplicationRecord.transaction do
        account = context.account

        unless account.update(context.account_params)
          context.fail!(
            error: account.errors.full_messages.to_sentence,
            details: account.errors.messages
          )
        end
      end
    end
  end
end
