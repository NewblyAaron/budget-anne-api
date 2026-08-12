# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Categories API", type: :request do
  let(:owner) { create(:user) }
  let(:member) { create(:user) }
  let(:non_member) { create(:user) }
  let(:group) { create(:group) }

  let!(:owner_membership) { create(:membership, group: group, user: owner, role: "owner") }
  let!(:member_membership) { create(:membership, group: group, user: member, role: "member") }

  def auth_headers(user)
    payload = { "user_id" => user.id, "type" => "access", "exp" => 1.day.from_now.to_i }
    token = JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
    { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json" }
  end

  describe "POST /groups/:group_id/categories" do
    let(:valid_params) { { category: { name: "Entertainment" } }.to_json }

    # [F4-T1-10] Unauthenticated requests return forbidden.
    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        post "/groups/#{group.id}/categories", params: valid_params
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      # [F4-T2-2] Creating categories in a group the user is not a member of returns not found.
      # [F4-T1-11] Non-group member requests to accounts/categories return not found.
      context "as non-member" do
        it "returns not found (F4-T2-2 / F4-T1-11)" do
          post "/groups/#{group.id}/categories", params: valid_params, headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F4-T1-6] Member CANNOT create categories in group (returns forbidden).
      context "as member" do
        it "returns forbidden (F4-T1-6)" do
          post "/groups/#{group.id}/categories", params: valid_params, headers: auth_headers(member)
          expect(response).to have_http_status(:forbidden)
        end
      end

      # [F2-T1-1] POST /groups/:group_id/categories creates a category for owner.
      context "as owner" do
        it "creates a category (F2-T1-1)" do
          expect {
            post "/groups/#{group.id}/categories", params: valid_params, headers: auth_headers(owner)
          }.to change(Categories::Category, :count).by(1)
          expect(response).to have_http_status(:created)
          expect(JSON.parse(response.body)["name"]).to eq("Entertainment")
        end

        # [F2-T2-1] POST with blank name returns unprocessable_content.
        it "rejects blank name (F2-T2-1)" do
          post "/groups/#{group.id}/categories", params: { category: { name: "" } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:unprocessable_content)
        end

        # [F2-T2-2] POST with duplicate name in the same group returns unprocessable_content (uniqueness).
        it "rejects duplicate name in same group (F2-T2-2)" do
          create(:category, group: group, name: "Health")
          post "/groups/#{group.id}/categories", params: { category: { name: "Health" } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:unprocessable_content)
        end

        # [F2-T2-3] POST with duplicate name in a different group is allowed.
        it "allows duplicate name in different group (F2-T2-3)" do
          other_group = create(:group)
          create(:membership, group: other_group, user: owner, role: "owner")
          create(:category, group: other_group, name: "Health")

          expect {
            post "/groups/#{group.id}/categories", params: { category: { name: "Health" } }.to_json, headers: auth_headers(owner)
          }.to change(Categories::Category, :count).by(1)
          expect(response).to have_http_status(:created)
        end
      end
    end
  end

  describe "GET /groups/:group_id/categories" do
    let!(:cat1) { create(:category, group: group, name: "Fun") }
    let!(:cat2) { create(:category, group: group, name: "Work") }

    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        get "/groups/#{group.id}/categories"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      # [F4-T2-1] Reading categories from a group the user is not a member of returns not found.
      # [F4-T1-11] Non-group member requests to accounts/categories return not found.
      context "as non-member" do
        it "returns not found (F4-T2-1 / F4-T1-11)" do
          get "/groups/#{group.id}/categories", headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F2-T1-2] GET lists all categories for owner.
      context "as owner" do
        it "lists all categories (F2-T1-2)" do
          get "/groups/#{group.id}/categories", headers: auth_headers(owner)
          expect(response).to have_http_status(:ok)
          json = JSON.parse(response.body)
          expect(json.size).to eq(2)
          expect(json.map { |c| c["name"] }).to contain_exactly("Fun", "Work")
        end
      end

      # [F4-T1-9] Member CAN read categories (index) in group (returns ok).
      context "as member" do
        it "allows listing categories (F4-T1-9)" do
          get "/groups/#{group.id}/categories", headers: auth_headers(member)
          expect(response).to have_http_status(:ok)
        end
      end
    end
  end

  describe "GET /groups/:group_id/categories/:id" do
    let!(:category) { create(:category, group: group, name: "Groceries") }

    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        get "/groups/#{group.id}/categories/#{category.id}"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as non-member" do
        it "returns not found (F4-T1-11)" do
          get "/groups/#{group.id}/categories/#{category.id}", headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F2-T1-3] GET returns category details.
      context "as owner" do
        it "returns category details (F2-T1-3)" do
          get "/groups/#{group.id}/categories/#{category.id}", headers: auth_headers(owner)
          expect(response).to have_http_status(:ok)
          expect(JSON.parse(response.body)["name"]).to eq("Groceries")
        end
      end

      # [F4-T1-9] Member CAN read categories (show) in group.
      context "as member" do
        it "allows viewing details (F4-T1-9)" do
          get "/groups/#{group.id}/categories/#{category.id}", headers: auth_headers(member)
          expect(response).to have_http_status(:ok)
        end
      end

      # [F2-T2-6] Requesting a non-existent category ID returns not found.
      context "with non-existent ID" do
        it "returns not found (F2-T2-6)" do
          get "/groups/#{group.id}/categories/99999", headers: auth_headers(owner)
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end

  describe "PATCH /groups/:group_id/categories/:id" do
    let!(:category) { create(:category, group: group, name: "Rent") }

    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        patch "/groups/#{group.id}/categories/#{category.id}", params: { category: { name: "Update" } }.to_json
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as non-member" do
        it "returns not found (F4-T1-11)" do
          patch "/groups/#{group.id}/categories/#{category.id}", params: { category: { name: "Update" } }.to_json, headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F4-T1-7] Member CANNOT update categories in group (returns forbidden).
      context "as member" do
        it "returns forbidden (F4-T1-7)" do
          patch "/groups/#{group.id}/categories/#{category.id}", params: { category: { name: "Update" } }.to_json, headers: auth_headers(member)
          expect(response).to have_http_status(:forbidden)
        end
      end

      # [F2-T1-4] PATCH updates category name.
      context "as owner" do
        it "updates category name successfully (F2-T1-4)" do
          patch "/groups/#{group.id}/categories/#{category.id}", params: { category: { name: "Housing Rent" } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:ok)
          expect(category.reload.name).to eq("Housing Rent")
        end

        # [F2-T2-4] PATCH with blank name returns unprocessable_content.
        it "rejects blank name (F2-T2-4)" do
          patch "/groups/#{group.id}/categories/#{category.id}", params: { category: { name: "" } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:unprocessable_content)
        end

        # [F2-T2-5] PATCH with name matching another category in the same group returns unprocessable_content.
        it "rejects name matching another category in same group (F2-T2-5)" do
          create(:category, group: group, name: "Groceries")
          patch "/groups/#{group.id}/categories/#{category.id}", params: { category: { name: "Groceries" } }.to_json, headers: auth_headers(owner)
          expect(response).to have_http_status(:unprocessable_content)
        end
      end
    end
  end

  describe "DELETE /groups/:group_id/categories/:id" do
    let!(:category) { create(:category, group: group, name: "Salary") }

    context "when unauthenticated" do
      it "returns forbidden (F4-T1-10)" do
        delete "/groups/#{group.id}/categories/#{category.id}"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as non-member" do
        it "returns not found (F4-T1-11)" do
          delete "/groups/#{group.id}/categories/#{category.id}", headers: auth_headers(non_member)
          expect(response).to have_http_status(:not_found)
        end
      end

      # [F4-T1-8] Member CANNOT delete categories in group (returns forbidden).
      context "as member" do
        it "returns forbidden (F4-T1-8)" do
          delete "/groups/#{group.id}/categories/#{category.id}", headers: auth_headers(member)
          expect(response).to have_http_status(:forbidden)
        end
      end

      # [F2-T1-5] DELETE deletes category.
      context "as owner" do
        it "deletes the category (F2-T1-5)" do
          expect {
            delete "/groups/#{group.id}/categories/#{category.id}", headers: auth_headers(owner)
          }.to change(Categories::Category, :count).by(-1)
          expect(response).to have_http_status(:ok)
        end
      end
    end
  end

  describe "F3: Default Categories Seeding Scenarios" do
    # [F3-T1-1] Group creation via POST /groups automatically seeds default categories.
    # [F3-T1-4] Default categories have the exact names: Groceries, Utilities, Rent, Salary.
    # [F3-T1-5] The database creates exactly 4 categories upon group creation.
    it "seeds exactly 4 categories with correct names on group creation (F3-T1-1 / F3-T1-4 / F3-T1-5)" do
      expect {
        post "/groups", params: { name: "Family", currency: "PHP" }.to_json, headers: auth_headers(owner)
      }.to change(Groups::Group, :count).by(1).and change(Categories::Category, :count).by(4)

      group_id = JSON.parse(response.body)["id"]
      seeded_names = Categories::Category.where(group_id: group_id).pluck(:name)
      expect(seeded_names).to contain_exactly("Groceries", "Utilities", "Rent", "Salary")
    end

    # [F3-T1-2] Creating a second group has its own independent default categories seeded.
    # [F3-T1-3] Seeded categories belong strictly to the created group.
    # [F3-T2-2] Seeding handles pre-existing categories in other groups without collision.
    it "seeds independent categories per group without collision (F3-T1-2 / F3-T1-3 / F3-T2-2)" do
      post "/groups", params: { name: "Group 1", currency: "PHP" }.to_json, headers: auth_headers(owner)
      g1_id = JSON.parse(response.body)["id"]

      post "/groups", params: { name: "Group 2", currency: "PHP" }.to_json, headers: auth_headers(owner)
      g2_id = JSON.parse(response.body)["id"]

      expect(Categories::Category.where(group_id: g1_id).count).to eq(4)
      expect(Categories::Category.where(group_id: g2_id).count).to eq(4)
      expect(Categories::Category.where(group_id: g1_id).pluck(:id)).not_to include(*Categories::Category.where(group_id: g2_id).pluck(:id))
    end

    # [F3-T2-1] Creating a group with a blank name does not seed categories (transaction rollback).
    it "rolls back category creation if group creation fails (F3-T2-1 / F3-T2-5)" do
      expect {
        post "/groups", params: { name: "", currency: "PHP" }.to_json, headers: auth_headers(owner)
      }.to change(Groups::Group, :count).by(0).and change(Categories::Category, :count).by(0)
      expect(response).to have_http_status(:unprocessable_content)
    end

    # [F3-T2-3] Default categories seeding works with extreme group names (e.g. symbols, long names).
    it "works with extreme group names (F3-T2-3)" do
      expect {
        post "/groups", params: { name: "A" * 100 + "!@#$%", currency: "PHP" }.to_json, headers: auth_headers(owner)
      }.to change(Groups::Group, :count).by(1).and change(Categories::Category, :count).by(4)
    end

    # [F3-T2-4] Creating group via interactor also seeds default categories (verifying integration).
    it "seeds categories when group is created via the CreateGroup interactor (F3-T2-4)" do
      context = Groups::CreateGroup.call(name: "Interactor Group", currency: "PHP", user: owner)
      expect(context.success?).to be(true)
      expect(context.group.categories.pluck(:name)).to contain_exactly("Groceries", "Utilities", "Rent", "Salary")
    end
  end

  describe "F4: Dynamic Role & Member Authorization Cases" do
    # [F4-T2-4] Changing a user's role from owner to member dynamically restricts category mutation.
    it "dynamically restricts category mutation when owner role changes to member (F4-T2-4)" do
      # Initially owner
      post "/groups/#{group.id}/categories", params: { category: { name: "Gifts" } }.to_json, headers: auth_headers(owner)
      expect(response).to have_http_status(:created)

      # Downgrade to member
      owner_membership.update!(role: "member")

      # Try creating again
      post "/groups/#{group.id}/categories", params: { category: { name: "Taxes" } }.to_json, headers: auth_headers(owner)
      expect(response).to have_http_status(:forbidden)
    end

    # [F4-T2-5] Changing a user's role from member to owner dynamically permits category mutation.
    it "dynamically permits category mutation when member role is upgraded to owner (F4-T2-5)" do
      # Initially member
      post "/groups/#{group.id}/categories", params: { category: { name: "Gifts" } }.to_json, headers: auth_headers(member)
      expect(response).to have_http_status(:forbidden)

      # Upgrade to owner
      member_membership.update!(role: "owner")

      # Try creating again
      post "/groups/#{group.id}/categories", params: { category: { name: "Gifts" } }.to_json, headers: auth_headers(member)
      expect(response).to have_http_status(:created)
    end
  end

  describe "Cross-Feature Combinations & Complex Scenarios" do
    # [F2xF3-T3-2] Owner deletes a default seeded category, and creates a new category with the same name — succeeds.
    it "allows recreation of a deleted default category name (F2xF3-T3-2)" do
      # Setup default seeded categories by creating a group via interactor
      context = Groups::CreateGroup.call(name: "Temp Group", currency: "PHP", user: owner)
      g = context.group
      cat = g.categories.find_by(name: "Rent")

      # Delete Rent
      delete "/groups/#{g.id}/categories/#{cat.id}", headers: auth_headers(owner)
      expect(response).to have_http_status(:ok)

      # Re-create Rent
      post "/groups/#{g.id}/categories", params: { category: { name: "Rent" } }.to_json, headers: auth_headers(owner)
      expect(response).to have_http_status(:created)
    end

    # [F2xF4-T3-4] Member tries to update a default category (fails), but owner updates it successfully.
    it "restricts default category updates to owner (F2xF4-T3-4)" do
      context = Groups::CreateGroup.call(name: "Temp Group", currency: "PHP", user: owner)
      g = context.group
      create(:membership, group: g, user: member, role: "member")
      cat = g.categories.find_by(name: "Rent")

      # Member attempts update -> forbidden
      patch "/groups/#{g.id}/categories/#{cat.id}", params: { category: { name: "Housing" } }.to_json, headers: auth_headers(member)
      expect(response).to have_http_status(:forbidden)

      # Owner attempts update -> succeeds
      patch "/groups/#{g.id}/categories/#{cat.id}", params: { category: { name: "Housing" } }.to_json, headers: auth_headers(owner)
      expect(response).to have_http_status(:ok)
    end

    # [F3xF4-T3-5] Newly joined member can read the default categories but not modify them.
    it "allows new members to read but not modify default categories (F3xF4-T3-5)" do
      context = Groups::CreateGroup.call(name: "Temp Group", currency: "PHP", user: owner)
      g = context.group
      cat = g.categories.find_by(name: "Rent")

      # Join as member
      create(:membership, group: g, user: member, role: "member")

      # Read -> ok
      get "/groups/#{g.id}/categories", headers: auth_headers(member)
      expect(response).to have_http_status(:ok)

      # Modify -> forbidden
      patch "/groups/#{g.id}/categories/#{cat.id}", params: { category: { name: "Housing" } }.to_json, headers: auth_headers(member)
      expect(response).to have_http_status(:forbidden)
    end

    # [F-T4-2: Owner Category Customization]
    it "verifies owner category customization sequence (F-T4-2)" do
      context = Groups::CreateGroup.call(name: "Temp Group", currency: "PHP", user: owner)
      g = context.group
      headers = auth_headers(owner)

      # 1. View default categories
      get "/groups/#{g.id}/categories", headers: headers
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body).map { |c| c["name"] }).to contain_exactly("Groceries", "Utilities", "Rent", "Salary")

      # 2. Update "Rent" to "Housing Rent"
      rent_cat = g.categories.find_by!(name: "Rent")
      patch "/groups/#{g.id}/categories/#{rent_cat.id}", params: { category: { name: "Housing Rent" } }.to_json, headers: headers
      expect(response).to have_http_status(:ok)

      # 3. Delete "Salary"
      salary_cat = g.categories.find_by!(name: "Salary")
      delete "/groups/#{g.id}/categories/#{salary_cat.id}", headers: headers
      expect(response).to have_http_status(:ok)

      # 4. Add "Investment Income" and "Freelance"
      post "/groups/#{g.id}/categories", params: { category: { name: "Investment Income" } }.to_json, headers: headers
      expect(response).to have_http_status(:created)

      post "/groups/#{g.id}/categories", params: { category: { name: "Freelance" } }.to_json, headers: headers
      expect(response).to have_http_status(:created)

      # 5. List and verify
      get "/groups/#{g.id}/categories", headers: headers
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body).map { |c| c["name"] }).to contain_exactly("Groceries", "Utilities", "Housing Rent", "Investment Income", "Freelance")
    end

    # [F-T4-3: Collaboration Lifecycle]
    it "verifies collaboration lifecycle (F-T4-3)" do
      # 1. Owner creates group and checking account
      g_context = Groups::CreateGroup.call(name: "Shared Group", currency: "PHP", user: owner)
      g = g_context.group
      o_headers = auth_headers(owner)

      post "/groups/#{g.id}/accounts", params: { account: { name: "checking", account_type: "bank_account", balance: 1000.0 } }.to_json, headers: o_headers
      expect(response).to have_http_status(:created)
      checking_acct_id = JSON.parse(response.body)["id"]

      # 2. Invite member and member joins
      create(:membership, group: g, user: member, role: "member")
      m_headers = auth_headers(member)

      # 3. Member views accounts/categories
      get "/groups/#{g.id}/accounts", headers: m_headers
      expect(response).to have_http_status(:ok)
      get "/groups/#{g.id}/categories", headers: m_headers
      expect(response).to have_http_status(:ok)

      # 4. Member creates credit card account
      post "/groups/#{g.id}/accounts", params: { account: { name: "credit card", account_type: "credit_card", balance: 0.0 } }.to_json, headers: m_headers
      expect(response).to have_http_status(:created)

      # 5. Member updates checking account balance
      patch "/groups/#{g.id}/accounts/#{checking_acct_id}", params: { account: { balance: 950.0 } }.to_json, headers: m_headers
      expect(response).to have_http_status(:ok)

      # 6. Member tries to rename "Groceries" -> forbidden
      groceries_cat = g.categories.find_by!(name: "Groceries")
      patch "/groups/#{g.id}/categories/#{groceries_cat.id}", params: { category: { name: "Food" } }.to_json, headers: m_headers
      expect(response).to have_http_status(:forbidden)

      # 7. Owner deletes "Groceries" -> succeeds
      delete "/groups/#{g.id}/categories/#{groceries_cat.id}", headers: o_headers
      expect(response).to have_http_status(:ok)
    end

    # [F-T4-4: Multi-Group Workspace]
    it "prevents data leakage in a multi-group workspace (F-T4-4)" do
      # User belongs to Group 1 (owner) and Group 2 (member)
      g1_context = Groups::CreateGroup.call(name: "Group 1", currency: "PHP", user: owner)
      g1 = g1_context.group
      g2 = create(:group, name: "Group 2")
      create(:membership, group: g2, user: owner, role: "member")

      headers = auth_headers(owner)

      # In Group 1 (owner): create Savings account and Hobbies category
      post "/groups/#{g1.id}/accounts", params: { account: { name: "Savings", account_type: "bank_account", balance: 100.0 } }.to_json, headers: headers
      expect(response).to have_http_status(:created)

      post "/groups/#{g1.id}/categories", params: { category: { name: "Hobbies" } }.to_json, headers: headers
      expect(response).to have_http_status(:created)

      # In Group 2 (member): create Checking account (allowed), but blocked from creating Hobbies category (forbidden)
      post "/groups/#{g2.id}/accounts", params: { account: { name: "Checking", account_type: "bank_account", balance: 200.0 } }.to_json, headers: headers
      expect(response).to have_http_status(:created)

      post "/groups/#{g2.id}/categories", params: { category: { name: "Hobbies" } }.to_json, headers: headers
      expect(response).to have_http_status(:forbidden)
    end

    # [F-T4-5: Full Initialization]
    it "verifies full initialization sequence (F-T4-5)" do
      g_context = Groups::CreateGroup.call(name: "Init Group", currency: "PHP", user: owner)
      g = g_context.group
      headers = auth_headers(owner)

      # 1. Attempt invalid updates (blank name)
      post "/groups/#{g.id}/accounts", params: { account: { name: "", account_type: "wallet", balance: 0.0 } }.to_json, headers: headers
      expect(response).to have_http_status(:unprocessable_content)

      post "/groups/#{g.id}/categories", params: { category: { name: "" } }.to_json, headers: headers
      expect(response).to have_http_status(:unprocessable_content)

      # 2. Successfully initialize 2 accounts and 3 categories (in addition to the 4 seeded ones)
      post "/groups/#{g.id}/accounts", params: { account: { name: "Cash", account_type: "wallet", balance: 50.0 } }.to_json, headers: headers
      cash_id = JSON.parse(response.body)["id"]
      post "/groups/#{g.id}/accounts", params: { account: { name: "Card", account_type: "credit_card", balance: 0.0 } }.to_json, headers: headers

      post "/groups/#{g.id}/categories", params: { category: { name: "Entertainment" } }.to_json, headers: headers
      ent_id = JSON.parse(response.body)["id"]
      post "/groups/#{g.id}/categories", params: { category: { name: "Transport" } }.to_json, headers: headers
      post "/groups/#{g.id}/categories", params: { category: { name: "Subscriptions" } }.to_json, headers: headers

      # 3. Verify counts
      get "/groups/#{g.id}/accounts", headers: headers
      expect(JSON.parse(response.body).size).to eq(2)

      get "/groups/#{g.id}/categories", headers: headers
      expect(JSON.parse(response.body).size).to eq(7) # 4 default + 3 custom

      # 4. Delete one account and one category
      delete "/groups/#{g.id}/accounts/#{cash_id}", headers: headers
      expect(response).to have_http_status(:ok)

      delete "/groups/#{g.id}/categories/#{ent_id}", headers: headers
      expect(response).to have_http_status(:ok)
    end
  end
end
