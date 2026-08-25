# frozen_string_literal: true

class ProcessRecurringTransactionsJob < ApplicationJob
  queue_as :default

  def perform
    RecurringTransactions::ProcessAutoLoggedRecurringTransactions.call
    RecurringTransactions::GenerateRecurringReminders.call
  end
end
