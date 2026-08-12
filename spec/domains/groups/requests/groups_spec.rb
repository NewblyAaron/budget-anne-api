require "rails_helper"

RSpec.describe "Groups API", type: :request do
  let(:user) { create(:user) }
  let(:token) do
    payload = { "user_id" => user.id, "type" => "access", "exp" => 1.day.from_now.to_i }
    JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
  end
  let(:headers) { { "Authorization" => "Bearer #{token}" } }

  describe "GET /groups" do
    context "when unauthenticated" do
      it "returns forbidden" do
        get "/groups"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      let!(:group1) { create(:group, name: "Group 1") }
      let!(:group2) { create(:group, name: "Group 2") }

      before do
        create(:membership, group: group1, user: user, role: "owner")
        create(:membership, group: group2, user: user, role: "member")
      end

      it "returns all groups the user is a member of" do
        get "/groups", headers: headers
        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)
        expect(json.size).to eq(2)
        expect(json.map { |g| g["name"] }).to contain_exactly("Group 1", "Group 2")
        expect(json.map { |g| g["role"] }).to contain_exactly("owner", "member")
      end
    end
  end

  describe "GET /groups/:id" do
    let(:group) { create(:group) }

    context "when unauthenticated" do
      it "returns forbidden" do
        get "/groups/#{group.id}"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as a member" do
        before { create(:membership, group: group, user: user, role: "member") }

        it "returns group details" do
          get "/groups/#{group.id}", headers: headers
          expect(response).to have_http_status(:ok)

          json = JSON.parse(response.body)
          expect(json["id"]).to eq(group.id)
          expect(json["name"]).to eq(group.name)
          expect(json["role"]).to eq("member")
        end
      end

      context "as a non-member" do
        it "returns not found" do
          get "/groups/#{group.id}", headers: headers
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end

  describe "POST /groups" do
    let(:valid_params) { { name: "New Family Group", currency: "PHP" } }

    context "when unauthenticated" do
      it "returns forbidden" do
        post "/groups", params: valid_params
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "with valid parameters" do
        it "creates a new group and returns status created" do
          expect {
            post "/groups", params: valid_params, headers: headers
          }.to change(Groups::Group, :count).by(1).and change(Groups::Membership, :count).by(1)

          expect(response).to have_http_status(:created)
          json = JSON.parse(response.body)
          expect(json["name"]).to eq("New Family Group")
          expect(json["role"]).to eq("owner")
        end
      end

      context "with invalid parameters" do
        it "returns unprocessable content" do
          post "/groups", params: { name: "", currency: "USD" }, headers: headers
          expect(response).to have_http_status(:unprocessable_content)
        end
      end
    end
  end

  describe "PATCH /groups/:id" do
    let(:group) { create(:group) }

    context "when unauthenticated" do
      it "returns forbidden" do
        patch "/groups/#{group.id}", params: { name: "Update" }
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as owner" do
        before { create(:membership, group: group, user: user, role: "owner") }

        context "with valid parameters" do
          it "updates the group" do
            patch "/groups/#{group.id}", params: { name: "Updated Name" }, headers: headers
            expect(response).to have_http_status(:ok)
            expect(group.reload.name).to eq("Updated Name")
          end
        end

        context "with invalid parameters" do
          it "returns unprocessable content" do
            patch "/groups/#{group.id}", params: { name: "" }, headers: headers
            expect(response).to have_http_status(:unprocessable_content)
          end
        end
      end

      context "as member" do
        before { create(:membership, group: group, user: user, role: "member") }

        it "returns forbidden" do
          patch "/groups/#{group.id}", params: { name: "Hack" }, headers: headers
          expect(response).to have_http_status(:forbidden)
        end
      end

      context "as non-member" do
        it "returns not found" do
          patch "/groups/#{group.id}", params: { name: "Hack" }, headers: headers
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end

  describe "DELETE /groups/:id" do
    let(:group) { create(:group) }

    context "when unauthenticated" do
      it "returns forbidden" do
        delete "/groups/#{group.id}"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as owner" do
        before { create(:membership, group: group, user: user, role: "owner") }

        it "deletes the group" do
          expect {
            delete "/groups/#{group.id}", headers: headers
          }.to change(Groups::Group, :count).by(-1)

          expect(response).to have_http_status(:ok)
        end

        it "returns unprocessable content if deletion fails" do
          allow_any_instance_of(Groups::Group).to receive(:destroy).and_return(false)
          delete "/groups/#{group.id}", headers: headers
          expect(response).to have_http_status(:unprocessable_content)
          json = JSON.parse(response.body)
          expect(json["code"]).to eq("delete_failed")
        end
      end

      context "as member" do
        before { create(:membership, group: group, user: user, role: "member") }

        it "returns forbidden" do
          delete "/groups/#{group.id}", headers: headers
          expect(response).to have_http_status(:forbidden)
        end
      end

      context "as non-member" do
        it "returns not found" do
          delete "/groups/#{group.id}", headers: headers
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end
end
