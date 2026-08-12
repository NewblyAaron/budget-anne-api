# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Accounts API", type: :request do
  let(:owner) { create(:user) }
  let(:member) { create(:user) }
  let(:non_member) { create(:user) }
  let(:group) { create(:group) }

  let!(:owner_membership) { create(:membership, group: group, user: owner, role: "owner") }
  let!(:member_membership) { create(:membership, group: group, user: member, role: "member") }

  # Token and Header Helpers
  def auth_headers(user)
    payload = { "user_id" => user.id, "type" => "access", "exp" => 1.day.from_now.to_i }
    token = JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
    { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }
  end

  describe "POST /groups/:group_id/accounts" do
    let(:valid_params) { { account: { name: "Cash Wallet", account_type: "wallet", balance: 500.0 } }.to_json }

    # [F4-T1-10] Unauthenticated requests to accounts/categories return forbidden.
    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        post "/groups/#{group.id}/accounts", params: valid_params, headers: { "Content-Type" => "application/json" }
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      # [F4-T1-11] Non-group member requests to accounts/categories return not found.
      context "as a non-member" do
        it "returns not found (F4-T1-11)" do
          post "/groups/#{group.id}/accounts", params: valid_params, headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F1-T1-1] POST creates a wallet account for owner.
      context "as owner" do
        it "creates a wallet account successfully (F1-T1-1)" do
          expect {
            post "/groups/#{group.id}/accounts", params: { account: { name: "My Wallet", account_type: "wallet", balance: 100.0 } }.to_json, headers: auth_headers(owner)
          }.to change(Accounts::Account, :count).by(1)
          expect(response).to have_http_status(:created)
          json = JSON.parse(response.body)
          expect(json["name"]).to eq("My Wallet")
          expect(json["account_type"]).to eq("wallet")
          expect(BigDecimal(json["balance"])).to eq(100.0)
        end
      end

      # [F1-T1-2] POST creates a bank_account account for member.
      # [F4-T1-1] Member can create accounts in group.
      context "as member" do
        it "creates a bank_account account successfully (F1-T1-2 / F4-T1-1)" do
          expect {
            post "/groups/#{group.id}/accounts", params: { account: { name: "Savings", account_type: "bank_account", balance: 1500.0 } }.to_json, headers: auth_headers(member)
          }.to change(Accounts::Account, :count).by(1)
          expect(response).to have_http_status(:created)
          json = JSON.parse(response.body)
          expect(json["name"]).to eq("Savings")
          expect(json["account_type"]).to eq("bank_account")
        end
      end

      # Boundary Cases
      context "with invalid parameters" do
        # [F1-T2-1] POST with blank name returns unprocessable_content.
        it "rejects blank name (F1-T2-1)" do
          post "/groups/#{group.id}/accounts", params: { account: { name: "", account_type: "wallet", balance: 10.0 } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:unprocessable_content)
        end

        # [F1-T2-2] POST with missing balance returns unprocessable_content.
        it "rejects missing balance (F1-T2-2)" do
          post "/groups/#{group.id}/accounts", params: { account: { name: "Cash", account_type: "wallet" } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:unprocessable_content)
        end

        # [F1-T2-3] POST with invalid account_type returns unprocessable_content.
        it "rejects invalid account type (F1-T2-3)" do
          post "/groups/#{group.id}/accounts", params: { account: { name: "Cash", account_type: "invalid_type", balance: 0.0 } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:unprocessable_content)
        end
      end
    end
  end

  describe "GET /groups/:group_id/accounts" do
    let!(:account1) { create(:account, group: group, name: "Wallet A", account_type: "wallet", balance: 100.0) }
    let!(:account2) { create(:account, group: group, name: "Card B", account_type: "credit_card", balance: -50.0) }

    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        get "/groups/#{group.id}/accounts"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as a non-member" do
        it "returns not found (F4-T1-11)" do
          get "/groups/#{group.id}/accounts", headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F1-T1-3] GET lists all accounts for owner.
      context "as owner" do
        it "lists all accounts in group (F1-T1-3)" do
          get "/groups/#{group.id}/accounts", headers: auth_headers(owner)
          expect(response).to have_http_status(:ok)
          json = JSON.parse(response.body)
          expect(json.size).to eq(2)
          expect(json.map { |a| a["name"] }).to contain_exactly("Wallet A", "Card B")
        end
      end

      # [F4-T1-2] Member can list accounts in group.
      context "as member" do
        it "lists all accounts for member (F4-T1-2)" do
          get "/groups/#{group.id}/accounts", headers: auth_headers(member)
          expect(response).to have_http_status(:ok)
          json = JSON.parse(response.body)
          expect(json.size).to eq(2)
        end
      end
    end
  end

  describe "GET /groups/:group_id/accounts/:id" do
    let!(:account) { create(:account, group: group, name: "checking", account_type: "bank_account", balance: 1000.0) }

    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        get "/groups/#{group.id}/accounts/#{account.id}"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as non-member" do
        it "returns not found (F4-T1-11)" do
          get "/groups/#{group.id}/accounts/#{account.id}", headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F1-T1-4] GET returns the account details for owner.
      context "as owner" do
        it "returns account details (F1-T1-4)" do
          get "/groups/#{group.id}/accounts/#{account.id}", headers: auth_headers(owner)
          expect(response).to have_http_status(:ok)
          json = JSON.parse(response.body)
          expect(json["id"]).to eq(account.id)
          expect(json["name"]).to eq("checking")
          expect(BigDecimal(json["balance"])).to eq(1000.0)
        end
      end

      # [F4-T1-3] Member can view accounts in group.
      context "as member" do
        it "returns account details for member (F4-T1-3)" do
          get "/groups/#{group.id}/accounts/#{account.id}", headers: auth_headers(member)
          expect(response).to have_http_status(:ok)
        end
      end

      # [F1-T2-6] Requesting a non-existent account ID returns not found.
      context "with non-existent ID" do
        it "returns not found (F1-T2-6)" do
          get "/groups/#{group.id}/accounts/99999", headers: auth_headers(owner)
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end

  describe "PATCH /groups/:group_id/accounts/:id" do
    let!(:account) { create(:account, group: group, name: "Pocket Cash", account_type: "wallet", balance: 50.0) }

    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        patch "/groups/#{group.id}/accounts/#{account.id}", params: { account: { name: "Update" } }.to_json
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      # [F4-T2-3] Editing accounts in a group the user is not a member of returns not found.
      context "as non-member" do
        it "returns not found (F4-T2-3 / F4-T1-11)" do
          patch "/groups/#{group.id}/accounts/#{account.id}", params: { account: { name: "Update" } }.to_json, headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F1-T1-5] PATCH updates account name, type, and balance.
      context "as owner" do
        it "updates name, type, and balance (F1-T1-5)" do
          patch "/groups/#{group.id}/accounts/#{account.id}", params: { account: { name: "Mega Cash", account_type: "bank_account", balance: 5000.0 } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:ok)
          account.reload
          expect(account.name).to eq("Mega Cash")
          expect(account.account_type).to eq("bank_account")
          expect(account.balance).to eq(5000.0)
        end

        # [F1-T2-4] PATCH with blank name returns unprocessable_content.
        it "rejects blank name (F1-T2-4)" do
          patch "/groups/#{group.id}/accounts/#{account.id}", params: { account: { name: "" } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:unprocessable_content)
        end

        # [F1-T2-5] PATCH with negative balance is allowed.
        it "allows negative balance (F1-T2-5)" do
          patch "/groups/#{group.id}/accounts/#{account.id}", params: { account: { balance: -200.0 } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:ok)
          expect(account.reload.balance).to eq(-200.0)
        end
      end

      # [F4-T1-4] Member can update accounts in group.
      context "as member" do
        it "updates the account successfully (F4-T1-4)" do
          patch "/groups/#{group.id}/accounts/#{account.id}", params: { account: { name: "Updated Pocket" } }.to_json, headers: auth_headers(member)
          expect(response).to have_http_status(:ok)
          expect(account.reload.name).to eq("Updated Pocket")
        end
      end
    end
  end

  describe "DELETE /groups/:group_id/accounts/:id" do
    let!(:account) { create(:account, group: group) }

    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        delete "/groups/#{group.id}/accounts/#{account.id}"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as non-member" do
        it "returns not found (F4-T1-11)" do
          delete "/groups/#{group.id}/accounts/#{account.id}", headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F4-T1-5] Member can delete accounts in group.
      context "as member" do
        it "deletes the account (F4-T1-5)" do
          expect {
            delete "/groups/#{group.id}/accounts/#{account.id}", headers: auth_headers(member)
          }.to change(Accounts::Account, :count).by(-1)
          expect(response).to have_http_status(:ok)
        end
      end

      # [F1-T1-6] DELETE deletes the account.
      context "as owner" do
        let!(:owner_account) { create(:account, group: group) }
        it "deletes the account (F1-T1-6)" do
          expect {
            delete "/groups/#{group.id}/accounts/#{owner_account.id}", headers: auth_headers(owner)
          }.to change(Accounts::Account, :count).by(-1)
          expect(response).to have_http_status(:ok)
        end
      end
    end
  end

  describe "Cross-Feature Combinations & Complex Scenarios" do
    # [F1xF2-T3-1] Creating an account with a name identical to a category name is allowed.
    it "allows account name to be identical to category name (F1xF2-T3-1)" do
      create(:category, group: group, name: "Groceries")
      post "/groups/#{group.id}/accounts", params: { account: { name: "Groceries", account_type: "wallet", balance: 50.0 } }.to_json, headers: auth_headers(owner)
      expect(response).to have_http_status(:created)
    end

    # [F1xF4-T3-3] Non-member user is blocked from editing an account, but when added as a member, is permitted to edit.
    it "transitions permissions as non-member becomes member (F1xF4-T3-3)" do
      account = create(:account, group: group)
      # Attempt edit as non-member
      patch "/groups/#{group.id}/accounts/#{account.id}", params: { account: { name: "New Name" } }.to_json, headers: auth_headers(non_member)
      expect(response).to have_http_status(:not_found)

      # Make them a member
      create(:membership, group: group, user: non_member, role: "member")

      # Attempt edit again
      patch "/groups/#{group.id}/accounts/#{account.id}", params: { account: { name: "New Name" } }.to_json, headers: auth_headers(non_member)
      expect(response).to have_http_status(:ok)
      expect(account.reload.name).to eq("New Name")
    end

    # [F1xF3-T3-6] Deleting accounts does not affect categories, and deleting categories does not affect accounts.
    it "ensures deleting accounts does not delete categories (F1xF3-T3-6)" do
      account = create(:account, group: group)
      category = create(:category, group: group)

      expect {
        delete "/groups/#{group.id}/accounts/#{account.id}", headers: auth_headers(owner)
      }.to change(Accounts::Account, :count).by(-1).and change(Categories::Category, :count).by(0)

      expect {
        delete "/groups/#{group.id}/categories/#{category.id}", headers: auth_headers(owner)
      }.to change(Categories::Category, :count).by(-1).and change(Accounts::Account, :count).by(0)
    end

    # [F-T4-1: Group Onboarding]
    it "verifies group onboarding sequence (F-T4-1)" do
      # 1. Sign up / Create Owner User via endpoint
      signup_params = {
        display_name: "Newbie User",
        email: "newbie_onboarding@example.com",
        password: "securepassword123",
        password_confirmation: "securepassword123"
      }
      post "/auth/signup", params: signup_params.to_json, headers: { "Content-Type" => "application/json" }
      expect(response).to have_http_status(:created)
      json_resp = JSON.parse(response.body)
      access_token = json_resp["access_token"]
      expect(access_token).to be_present

      headers = { "Authorization" => "Bearer #{access_token}", "Content-Type" => "application/json" }

      # 2. Create Group
      post "/groups", params: { name: "Newbie Group", currency: "PHP" }.to_json, headers: headers
      expect(response).to have_http_status(:created)
      group_id = JSON.parse(response.body)["id"]

      # 3. Create three accounts
      post "/groups/#{group_id}/accounts", params: { account: { name: "wallet", account_type: "wallet", balance: 50.0 } }.to_json, headers: headers
      expect(response).to have_http_status(:created)

      post "/groups/#{group_id}/accounts", params: { account: { name: "bank", account_type: "bank_account", balance: 150.0 } }.to_json, headers: headers
      expect(response).to have_http_status(:created)

      post "/groups/#{group_id}/accounts", params: { account: { name: "credit card", account_type: "credit_card", balance: -30.0 } }.to_json, headers: headers
      expect(response).to have_http_status(:created)

      # 4. List and verify balances
      get "/groups/#{group_id}/accounts", headers: headers
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json.size).to eq(3)
      expect(json.map { |a| BigDecimal(a["balance"]) }).to contain_exactly(50.0, 150.0, -30.0)
    end
  end
end
