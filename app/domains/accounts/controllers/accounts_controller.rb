# frozen_string_literal: true

module Accounts
  class AccountsController < ApplicationController
    def index
      group = current_group
      render json: group.accounts.map { |account| account_json(account) }, status: :ok
    end

    def show
      account = current_account
      render json: account_json(account), status: :ok
    end

    def create
      group = current_group
      result = Accounts::CreateAccount.call(
        group: group,
        name: account_params[:name],
        account_type: account_params[:account_type],
        balance: account_params[:balance]
      )

      if result.success?
        render json: account_json(result.account), status: :created
      else
        render json: { error: result.error, details: result.details }, status: :unprocessable_content
      end
    end

    def update
      result = Accounts::UpdateAccount.call(
        account: current_account,
        account_params: account_params.to_h
      )

      if result.success?
        render json: account_json(result.account), status: :ok
      else
        render json: { error: result.error, details: result.details }, status: :unprocessable_content
      end
    end

    def destroy
      Accounts::DestroyAccount.call(account: current_account)
      render json: { message: "Account successfully deleted." }, status: :ok
    end

    private

    def current_account
      current_group.accounts.find(params[:id])
    end

    def account_params
      params.require(:account).permit(:name, :account_type, :balance)
    end

    def account_json(account)
      {
        id: account.id,
        name: account.name,
        account_type: account.account_type,
        balance: account.balance.to_s("F"),
        group_id: account.group_id,
        created_at: account.created_at,
        updated_at: account.updated_at
      }
    end
  end
end
