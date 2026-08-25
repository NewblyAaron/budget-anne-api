# frozen_string_literal: true

module RecurringTransactions
  class RecurringTransactionsController < ApplicationController
    def index
      recurring = current_group.recurring_transactions
      render json: recurring.map { |r| recurring_transaction_json(r) }, status: :ok
    end

    def show
      recurring = current_group.recurring_transactions.find(params[:id])
      render json: recurring_transaction_json(recurring), status: :ok
    end

    def create
      result = RecurringTransactions::CreateRecurringTransaction.call(
        group: current_group,
        user: current_user,
        params: recurring_transaction_params
      )

      if result.success?
        render json: recurring_transaction_json(result.recurring_transaction), status: :created
      else
        render json: { error: result.error, details: result.details }, status: :unprocessable_content
      end
    end

    def update
      recurring = current_group.recurring_transactions.find(params[:id])
      result = RecurringTransactions::UpdateRecurringTransaction.call(
        recurring_transaction: recurring,
        user: current_user,
        params: recurring_transaction_params
      )

      if result.success?
        render json: recurring_transaction_json(result.recurring_transaction), status: :ok
      elsif result.code == :forbidden
        render json: { error: result.error }, status: :forbidden
      else
        render json: { error: result.error, details: result.details }, status: :unprocessable_content
      end
    end

    def destroy
      recurring = current_group.recurring_transactions.find(params[:id])
      result = RecurringTransactions::DestroyRecurringTransaction.call(
        recurring_transaction: recurring,
        user: current_user
      )

      if result.success?
        render json: { message: result.message }, status: :ok
      elsif result.code == :forbidden
        render json: { error: result.error }, status: :forbidden
      else
        render json: { error: result.error }, status: :unprocessable_content
      end
    end

    def log
      recurring = current_group.recurring_transactions.find(params[:id])
      result = RecurringTransactions::LogRecurringTransaction.call(
        recurring_transaction: recurring,
        user: current_user,
        group: current_group,
        params: log_params
      )

      if result.success?
        render json: {
          transaction: transaction_json(result.transaction),
          recurring_transaction: recurring_transaction_json(result.recurring_transaction)
        }, status: :created
      else
        render json: { error: result.error, details: result.details }, status: :unprocessable_content
      end
    end

    def calendar
      start_date = params[:start_date].present? ? Date.parse(params[:start_date]) : Date.current.beginning_of_month
      end_date = params[:end_date].present? ? Date.parse(params[:end_date]) : Date.current.end_of_month

      events = []
      current_group.recurring_transactions.find_each do |recurring|
        curr_due = recurring.next_due_date
        while curr_due <= end_date
          if curr_due >= start_date
            events << {
              id: recurring.id,
              name: recurring.name,
              amount: recurring.amount,
              transaction_type: recurring.transaction_type,
              frequency: recurring.frequency,
              due_date: curr_due,
              auto_logged: recurring.auto_logged,
              category_id: recurring.category_id,
              account_id: recurring.account_id,
              to_account_id: recurring.to_account_id
            }
          end
          next_date = recurring.calculate_next_date(curr_due)
          break unless next_date

          curr_due = next_date
        end
      end

      render json: events.sort_by { |e| e[:due_date] }, status: :ok
    end

    private

    def recurring_transaction_params
      raw_params = params.require(:recurring_transaction)
      {
        name: raw_params[:name],
        amount: raw_params[:amount],
        transaction_type: raw_params[:transaction_type],
        frequency: raw_params[:frequency],
        start_date: raw_params[:start_date],
        next_due_date: raw_params[:next_due_date],
        auto_logged: raw_params[:auto_logged],
        category_id: raw_params[:category_id],
        account_id: raw_params[:account_id],
        to_account_id: raw_params[:to_account_id],
        note: raw_params[:note]
      }.compact
    end

    def log_params
      raw_params = params[:transaction] || params
      {
        amount: raw_params[:amount],
        date: raw_params[:date],
        note: raw_params[:note]
      }.compact
    end

    def recurring_transaction_json(recurring)
      {
        id: recurring.id,
        name: recurring.name,
        amount: recurring.amount,
        transaction_type: recurring.transaction_type,
        frequency: recurring.frequency,
        start_date: recurring.start_date,
        next_due_date: recurring.next_due_date,
        auto_logged: recurring.auto_logged,
        category_id: recurring.category_id,
        account_id: recurring.account_id,
        to_account_id: recurring.to_account_id,
        user_id: recurring.user_id,
        group_id: recurring.group_id,
        note: recurring.note,
        created_at: recurring.created_at,
        updated_at: recurring.updated_at
      }
    end

    def transaction_json(transaction)
      {
        id: transaction.id,
        amount: transaction.amount,
        transaction_type: transaction.transaction_type,
        category_id: transaction.category_id,
        account_id: transaction.account_id,
        to_account_id: transaction.to_account_id,
        user_id: transaction.user_id,
        group_id: transaction.group_id,
        date: transaction.date,
        note: transaction.note,
        created_at: transaction.created_at,
        updated_at: transaction.updated_at
      }
    end
  end
end
