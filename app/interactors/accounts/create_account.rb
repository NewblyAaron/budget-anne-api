# frozen_string_literal: true

module Accounts
  class CreateAccount
    include Interactor

    def call
      ApplicationRecord.transaction do
        account = context.group.accounts.new(
          name: context.name,
          account_type: context.account_type,
          balance: context.balance
        )

        if account.save
          context.account = account
        else
          context.fail!(
            error: account.errors.full_messages.to_sentence,
            details: account.errors.messages
          )
        end
      end
    end
  end
end
