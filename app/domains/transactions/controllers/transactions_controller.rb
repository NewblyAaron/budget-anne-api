# frozen_string_literal: true

module Transactions
  class TransactionsController < ApplicationController
    def index
      transactions = current_group.transactions

      if params[:type].present?
        transactions = transactions.where(transaction_type: params[:type])
      end

      if params[:category_id].present?
        transactions = transactions.where(category_id: params[:category_id])
      end

      if params[:account_id].present?
        transactions = transactions.where("account_id = :acc OR to_account_id = :acc", acc: params[:account_id])
      end

      if params[:user_id].present?
        transactions = transactions.where(user_id: params[:user_id])
      end

      render json: transactions.map { |transaction| transaction_json(transaction) }, status: :ok
    end

    def show
      transaction = current_group.transactions.find(params[:id])
      render json: transaction_json(transaction), status: :ok
    end

    def create
      result = Transactions::CreateTransaction.call(
        group: current_group,
        user: current_user,
        params: transaction_params
      )

      if result.success?
        render json: transaction_json(result.transaction), status: :created
      else
        render json: { error: result.error, details: result.details }, status: :unprocessable_content
      end
    end

    def update
      transaction = current_group.transactions.find(params[:id])
      result = Transactions::UpdateTransaction.call(
        transaction: transaction,
        user: current_user,
        params: transaction_params
      )

      if result.success?
        render json: transaction_json(result.transaction), status: :ok
      elsif result.code == :forbidden
        render json: { error: result.error }, status: :forbidden
      else
        render json: { error: result.error, details: result.details }, status: :unprocessable_content
      end
    end

    def destroy
      transaction = current_group.transactions.find(params[:id])
      result = Transactions::DestroyTransaction.call(
        transaction: transaction,
        user: current_user
      )

      if result.success?
        render json: { message: "Transaction successfully deleted." }, status: :ok
      elsif result.code == :forbidden
        render json: { error: result.error }, status: :forbidden
      else
        render json: { error: result.error }, status: :unprocessable_content
      end
    end

    private

    def transaction_params
      raw_params = params.require(:transaction)
      {
        amount: raw_params[:amount],
        transaction_type: raw_params[:transaction_type],
        category_id: raw_params[:category_id],
        account_id: raw_params[:account_id],
        to_account_id: raw_params[:to_account_id],
        date: raw_params[:date],
        note: raw_params[:note]
      }.compact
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
