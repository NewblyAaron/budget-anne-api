require "rails_helper"

RSpec.describe "Group Memberships API", type: :request do
  let(:owner) { create(:user) }
  let(:member) { create(:user) }
  let(:other_member) { create(:user) }
  let(:non_member) { create(:user) }
  let(:group) { create(:group) }

  let!(:owner_membership) { create(:membership, group: group, user: owner, role: "owner") }
  let!(:member_membership) { create(:membership, group: group, user: member, role: "member") }
  let!(:other_membership) { create(:membership, group: group, user: other_member, role: "member") }

  let(:token) do
    payload = { "user_id" => member.id, "type" => "access", "exp" => 1.day.from_now.to_i }
    JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
  end
  let(:member_headers) { { "Authorization" => "Bearer #{token}" } }

  let(:owner_token) do
    payload = { "user_id" => owner.id, "type" => "access", "exp" => 1.day.from_now.to_i }
    JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
  end
  let(:owner_headers) { { "Authorization" => "Bearer #{owner_token}" } }

  let(:non_member_token) do
    payload = { "user_id" => non_member.id, "type" => "access", "exp" => 1.day.from_now.to_i }
    JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
  end
  let(:non_member_headers) { { "Authorization" => "Bearer #{non_member_token}" } }

  describe "GET /groups/:group_id/members" do
    context "when unauthenticated" do
      it "returns forbidden" do
        get "/groups/#{group.id}/members"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as a member" do
        it "returns a list of memberships" do
          get "/groups/#{group.id}/members", headers: member_headers
          expect(response).to have_http_status(:ok)
          json = JSON.parse(response.body)
          expect(json.size).to eq(3)
          expect(json.map { |m| m["role"] }).to contain_exactly("owner", "member", "member")
          expect(json.map { |m| m["user"]["id"] }).to contain_exactly(owner.id, member.id, other_member.id)
        end
      end

      context "as a non-member" do
        it "returns not found" do
          get "/groups/#{group.id}/members", headers: non_member_headers
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end

  describe "POST /groups/:group_id/memberships" do
    let!(:invitee) { create(:user, email: "invitee@example.com") }

    context "when unauthenticated" do
      it "returns forbidden" do
        post "/groups/#{group.id}/memberships", params: { email: "invitee@example.com" }
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as owner" do
        context "with valid email" do
          it "adds the member to the group" do
            expect {
              post "/groups/#{group.id}/memberships", params: { email: "invitee@example.com" }, headers: owner_headers
            }.to change(Groups::Membership, :count).by(1)

            expect(response).to have_http_status(:created)
            json = JSON.parse(response.body)
            expect(json["role"]).to eq("member")
            expect(json["user"]["email"]).to eq("invitee@example.com")
          end
        end

        context "with nonexistent email" do
          it "returns not found" do
            post "/groups/#{group.id}/memberships", params: { email: "none@example.com" }, headers: owner_headers
            expect(response).to have_http_status(:not_found)
          end
        end

        context "with missing email" do
          it "returns unprocessable content" do
            post "/groups/#{group.id}/memberships", params: { email: "" }, headers: owner_headers
            expect(response).to have_http_status(:unprocessable_content)
          end
        end
      end

      context "as member" do
        it "returns forbidden" do
          post "/groups/#{group.id}/memberships", params: { email: "invitee@example.com" }, headers: member_headers
          expect(response).to have_http_status(:forbidden)
        end
      end

      context "as non-member" do
        it "returns not found" do
          post "/groups/#{group.id}/memberships", params: { email: "invitee@example.com" }, headers: non_member_headers
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end

  describe "DELETE /groups/:group_id/memberships/:id" do
    context "when unauthenticated" do
      it "returns forbidden" do
        delete "/groups/#{group.id}/memberships/#{member_membership.id}"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      context "as owner" do
        it "removes a member successfully" do
          expect {
            delete "/groups/#{group.id}/memberships/#{member_membership.id}", headers: owner_headers
          }.to change(Groups::Membership, :count).by(-1)

          expect(response).to have_http_status(:ok)
        end

        it "cannot remove owner membership" do
          delete "/groups/#{group.id}/memberships/#{owner_membership.id}", headers: owner_headers
          expect(response).to have_http_status(:unprocessable_content)
        end
      end

      context "as member" do
        it "can leave the group" do
          expect {
            delete "/groups/#{group.id}/memberships/#{member_membership.id}", headers: member_headers
          }.to change(Groups::Membership, :count).by(-1)

          expect(response).to have_http_status(:ok)
        end

        it "cannot remove another member" do
          delete "/groups/#{group.id}/memberships/#{other_membership.id}", headers: member_headers
          expect(response).to have_http_status(:forbidden)
        end
      end

      context "as non-member" do
        it "returns not found" do
          delete "/groups/#{group.id}/memberships/#{member_membership.id}", headers: non_member_headers
          expect(response).to have_http_status(:not_found)
        end
      end

      context "when membership does not exist" do
        it "returns not found" do
          delete "/groups/#{group.id}/memberships/99999", headers: owner_headers
          expect(response).to have_http_status(:not_found)
        end
      end
    end
  end
end
