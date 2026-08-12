# frozen_string_literal: true

module Accounts
  class DestroyAccount
    include Interactor

    def call
      ApplicationRecord.transaction do
        context.account.destroy!
      end
    end
  end
end
