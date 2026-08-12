# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Transactions API", type: :request do
  let(:user) { create(:user) }
  let(:token) do
    payload = { "user_id" => user.id, "type" => "access", "exp" => 1.day.from_now.to_i }
    JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
  end
  let(:headers) { { "Authorization" => "Bearer #{token}" } }

  let(:group) { create(:group) }
  let!(:membership) { create(:membership, group: group, user: user, role: "owner") }
  let(:account) { create(:account, group: group, balance: 1000.00) }
  let(:category) { create(:category, group: group) }

  describe "GET /groups/:group_id/transactions" do
    let!(:tx1) { create(:transaction, group: group, user: user, account: account, category: category, amount: 100.00, transaction_type: "expense", date: Date.today) }
    let!(:tx2) { create(:transaction, group: group, user: user, account: account, amount: 200.00, transaction_type: "income", date: Date.yesterday) }

    context "when unauthenticated" do
      it "returns forbidden" do
        get "/groups/#{group.id}/transactions"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      it "returns all transactions in the group" do
        get "/groups/#{group.id}/transactions", headers: headers
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json.size).to eq(2)
      end

      it "filters by transaction type" do
        get "/groups/#{group.id}/transactions", params: { type: "expense" }, headers: headers
        json = JSON.parse(response.body)
        expect(json.size).to eq(1)
        expect(json.first["id"]).to eq(tx1.id)
      end

      it "filters by category_id" do
        get "/groups/#{group.id}/transactions", params: { category_id: category.id }, headers: headers
        json = JSON.parse(response.body)
        expect(json.size).to eq(1)
        expect(json.first["id"]).to eq(tx1.id)
      end

      it "filters by account_id" do
        get "/groups/#{group.id}/transactions", params: { account_id: account.id }, headers: headers
        json = JSON.parse(response.body)
        expect(json.size).to eq(2)
      end

      it "filters by user_id" do
        get "/groups/#{group.id}/transactions", params: { user_id: user.id }, headers: headers
        json = JSON.parse(response.body)
        expect(json.size).to eq(2)
      end
    end
  end

  describe "GET /groups/:group_id/transactions/:id" do
    let(:tx) { create(:transaction, group: group, user: user, account: account, amount: 100.00) }

    context "when authenticated" do
      it "returns transaction details" do
        get "/groups/#{group.id}/transactions/#{tx.id}", headers: headers
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["id"]).to eq(tx.id)
      end

      it "returns not found for non-existent transaction" do
        get "/groups/#{group.id}/transactions/9999", headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "POST /groups/:group_id/transactions" do
    let(:valid_params) do
      {
        transaction: {
          amount: 150.00,
          transaction_type: "expense",
          account_id: account.id,
          date: Date.today,
          note: "Launch"
        }
      }
    end

    context "when authenticated" do
      it "creates a transaction" do
        expect {
          post "/groups/#{group.id}/transactions", params: valid_params, headers: headers
        }.to change(Transactions::Transaction, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it "ignores unpermitted parameters like user_id" do
        params_with_extra = valid_params.deep_merge(transaction: { user_id: 9999, admin: true })
        post "/groups/#{group.id}/transactions", params: params_with_extra, headers: headers
        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["user_id"]).to eq(user.id)
      end

      it "returns unprocessable content for invalid parameters" do
        post "/groups/#{group.id}/transactions", params: { transaction: { amount: -50 } }, headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe "PATCH /groups/:group_id/transactions/:id" do
    let(:tx) { create(:transaction, group: group, user: user, account: account, amount: 100.00) }

    context "when authenticated" do
      it "updates the transaction" do
        patch "/groups/#{group.id}/transactions/#{tx.id}", params: { transaction: { amount: 150.00 } }, headers: headers
        expect(response).to have_http_status(:ok)
        expect(tx.reload.amount).to eq(150.00)
      end

      it "returns forbidden when member tries to update someone else's transaction" do
        other_user = create(:user)
        create(:membership, group: group, user: other_user, role: "member")
        other_token = JWT.encode({ "user_id" => other_user.id, "type" => "access", "exp" => 1.day.from_now.to_i }, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
        other_headers = { "Authorization" => "Bearer #{other_token}" }

        patch "/groups/#{group.id}/transactions/#{tx.id}", params: { transaction: { amount: 150.00 } }, headers: other_headers
        expect(response).to have_http_status(:forbidden)
      end

      it "returns unprocessable content for invalid update" do
        patch "/groups/#{group.id}/transactions/#{tx.id}", params: { transaction: { amount: -10.00 } }, headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe "DELETE /groups/:group_id/transactions/:id" do
    let!(:tx) { create(:transaction, group: group, user: user, account: account, amount: 100.00) }

    context "when authenticated" do
      it "deletes the transaction" do
        expect {
          delete "/groups/#{group.id}/transactions/#{tx.id}", headers: headers
        }.to change(Transactions::Transaction, :count).by(-1)

        expect(response).to have_http_status(:ok)
      end

      it "returns forbidden when member tries to delete someone else's transaction" do
        other_user = create(:user)
        create(:membership, group: group, user: other_user, role: "member")
        other_token = JWT.encode({ "user_id" => other_user.id, "type" => "access", "exp" => 1.day.from_now.to_i }, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
        other_headers = { "Authorization" => "Bearer #{other_token}" }

        delete "/groups/#{group.id}/transactions/#{tx.id}", headers: other_headers
        expect(response).to have_http_status(:forbidden)
      end

      it "returns unprocessable content when deletion fails unexpectedly" do
        failed_context = double(success?: false, error: "Something went wrong", code: :unprocessable_content)
        allow(Transactions::DestroyTransaction).to receive(:call).and_return(failed_context)

        delete "/groups/#{group.id}/transactions/#{tx.id}", headers: headers
        expect(response).to have_http_status(:unprocessable_content)
        expect(JSON.parse(response.body)["error"]).to eq("Something went wrong")
      end
    end
  end
end
