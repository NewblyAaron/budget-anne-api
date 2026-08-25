# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Recurring Transactions API", type: :request do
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

  describe "GET /groups/:group_id/recurring-transactions" do
    let!(:rec1) { create(:recurring_transaction, group: group, user: user, account: account, name: "Netflix") }
    let!(:rec2) { create(:recurring_transaction, group: group, user: user, account: account, name: "Spotify") }

    context "when unauthenticated" do
      it "returns forbidden" do
        get "/groups/#{group.id}/recurring-transactions"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      it "returns all recurring transactions for the group" do
        get "/groups/#{group.id}/recurring-transactions", headers: headers
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json.size).to eq(2)
      end
    end
  end

  describe "GET /groups/:group_id/recurring-transactions/:id" do
    let(:rec) { create(:recurring_transaction, group: group, user: user, account: account) }

    context "when authenticated" do
      it "returns details of recurring transaction" do
        get "/groups/#{group.id}/recurring-transactions/#{rec.id}", headers: headers
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["id"]).to eq(rec.id)
      end

      it "returns not found for non-existent ID" do
        get "/groups/#{group.id}/recurring-transactions/9999", headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "POST /groups/:group_id/recurring-transactions" do
    let(:valid_params) do
      {
        recurring_transaction: {
          name: "Gym Membership",
          amount: 49.99,
          transaction_type: "expense",
          frequency: "monthly",
          start_date: Date.current,
          account_id: account.id,
          category_id: category.id,
          auto_logged: false
        }
      }
    end

    context "when authenticated" do
      it "creates a recurring transaction" do
        expect {
          post "/groups/#{group.id}/recurring-transactions", params: valid_params, headers: headers
        }.to change(RecurringTransactions::RecurringTransaction, :count).by(1)

        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["name"]).to eq("Gym Membership")
      end

      it "returns unprocessable content for invalid parameters" do
        post "/groups/#{group.id}/recurring-transactions", params: { recurring_transaction: { name: "" } }, headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe "PATCH /groups/:group_id/recurring-transactions/:id" do
    let(:rec) { create(:recurring_transaction, group: group, user: user, account: account) }

    context "when authenticated" do
      it "updates the recurring transaction" do
        patch "/groups/#{group.id}/recurring-transactions/#{rec.id}", params: { recurring_transaction: { amount: 25.00 } }, headers: headers
        expect(response).to have_http_status(:ok)
        expect(rec.reload.amount).to eq(25.00)
      end

      it "returns forbidden when member tries to update someone else's recurring transaction" do
        other_user = create(:user)
        create(:membership, group: group, user: other_user, role: "member")
        other_token = JWT.encode({ "user_id" => other_user.id, "type" => "access", "exp" => 1.day.from_now.to_i }, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
        other_headers = { "Authorization" => "Bearer #{other_token}" }

        patch "/groups/#{group.id}/recurring-transactions/#{rec.id}", params: { recurring_transaction: { amount: 30.00 } }, headers: other_headers
        expect(response).to have_http_status(:forbidden)
      end

      it "returns unprocessable content for invalid update" do
        patch "/groups/#{group.id}/recurring-transactions/#{rec.id}", params: { recurring_transaction: { amount: -10.00 } }, headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe "DELETE /groups/:group_id/recurring-transactions/:id" do
    let!(:rec) { create(:recurring_transaction, group: group, user: user, account: account) }

    context "when authenticated" do
      it "deletes recurring transaction" do
        expect {
          delete "/groups/#{group.id}/recurring-transactions/#{rec.id}", headers: headers
        }.to change(RecurringTransactions::RecurringTransaction, :count).by(-1)

        expect(response).to have_http_status(:ok)
      end

      it "returns forbidden when member tries to delete someone else's recurring transaction" do
        other_user = create(:user)
        create(:membership, group: group, user: other_user, role: "member")
        other_token = JWT.encode({ "user_id" => other_user.id, "type" => "access", "exp" => 1.day.from_now.to_i }, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
        other_headers = { "Authorization" => "Bearer #{other_token}" }

        delete "/groups/#{group.id}/recurring-transactions/#{rec.id}", headers: other_headers
        expect(response).to have_http_status(:forbidden)
      end

      it "returns unprocessable content when destroy fails unexpectedly" do
        failed_context = double(success?: false, error: "Deletion error", code: :unprocessable_content)
        allow(RecurringTransactions::DestroyRecurringTransaction).to receive(:call).and_return(failed_context)

        delete "/groups/#{group.id}/recurring-transactions/#{rec.id}", headers: headers
        expect(response).to have_http_status(:unprocessable_content)
        expect(JSON.parse(response.body)["error"]).to eq("Deletion error")
      end
    end
  end

  describe "POST /groups/:group_id/recurring-transactions/:id/log" do
    let(:rec) { create(:recurring_transaction, group: group, user: user, account: account, amount: 100.00) }

    it "manually logs recurring transaction into ledger" do
      expect {
        post "/groups/#{group.id}/recurring-transactions/#{rec.id}/log", params: { amount: 110.00, note: "Paid extra" }, headers: headers
      }.to change(Transactions::Transaction, :count).by(1)

      expect(response).to have_http_status(:created)
      json = JSON.parse(response.body)
      expect(json["transaction"]["amount"]).to eq("110.0")
      expect(json["recurring_transaction"]["id"]).to eq(rec.id)
    end

    it "supports nested transaction params" do
      post "/groups/#{group.id}/recurring-transactions/#{rec.id}/log", params: { transaction: { amount: 120.00 } }, headers: headers
      expect(response).to have_http_status(:created)
    end

    it "returns unprocessable content when logging fails" do
      failed_context = double(success?: false, error: "Log error", details: {})
      allow(RecurringTransactions::LogRecurringTransaction).to receive(:call).and_return(failed_context)

      post "/groups/#{group.id}/recurring-transactions/#{rec.id}/log", headers: headers
      expect(response).to have_http_status(:unprocessable_content)
      expect(JSON.parse(response.body)["error"]).to eq("Log error")
    end
  end

  describe "GET /groups/:group_id/recurring-transactions/calendar" do
    let!(:rec) { create(:recurring_transaction, group: group, user: user, account: account, frequency: "weekly", next_due_date: Date.current.beginning_of_month) }
    let!(:far_rec) { create(:recurring_transaction, group: group, user: user, account: account, frequency: "yearly", next_due_date: Date.current + 2.years) }

    it "returns projected upcoming due dates on calendar within date range" do
      get "/groups/#{group.id}/recurring-transactions/calendar", params: { start_date: Date.current.beginning_of_month.to_s, end_date: Date.current.end_of_month.to_s }, headers: headers
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json.size).to be >= 1
    end

    it "handles recurring transactions starting before start_date or with invalid frequency" do
      create(:recurring_transaction, group: group, user: user, account: account, frequency: "daily", next_due_date: Date.current - 5.days)
      invalid_freq = create(:recurring_transaction, group: group, user: user, account: account, next_due_date: Date.current)
      invalid_freq.update_columns(frequency: "invalid")

      get "/groups/#{group.id}/recurring-transactions/calendar", params: { start_date: Date.current.to_s, end_date: (Date.current + 5.days).to_s }, headers: headers
      expect(response).to have_http_status(:ok)
    end

    it "uses default start_date and end_date when not provided" do
      get "/groups/#{group.id}/recurring-transactions/calendar", headers: headers
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json).to be_an(Array)
    end
  end
end
