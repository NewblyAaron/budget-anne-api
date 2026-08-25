# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Notifications API", type: :request do
  let(:user) { create(:user) }
  let(:token) do
    payload = { "user_id" => user.id, "type" => "access", "exp" => 1.day.from_now.to_i }
    JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
  end
  let(:headers) { { "Authorization" => "Bearer #{token}" } }

  let(:group) { create(:group) }
  let!(:membership) { create(:membership, group: group, user: user, role: "owner") }
  let!(:notif1) { create(:notification, group: group, user: user, title: "Bill due soon") }
  let!(:notif2) { create(:notification, group: group, user: user, title: "Credit card payment") }

  describe "GET /groups/:group_id/notifications" do
    context "when unauthenticated" do
      it "returns forbidden" do
        get "/groups/#{group.id}/notifications"
        expect(response).to have_http_status(:forbidden)
      end
    end

    context "when authenticated" do
      it "returns user notifications in group" do
        get "/groups/#{group.id}/notifications", headers: headers
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json.size).to eq(2)
      end
    end
  end

  describe "PATCH /groups/:group_id/notifications/:id/read" do
    context "when authenticated" do
      it "marks notification as read" do
        expect(notif1.read_at).to be_nil
        patch "/groups/#{group.id}/notifications/#{notif1.id}/read", headers: headers
        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["read_at"]).not_to be_nil
        expect(notif1.reload.read_at).not_to be_nil
      end

      it "returns not found for notification belonging to another user" do
        other_notif = create(:notification, group: group, user: create(:user))
        patch "/groups/#{group.id}/notifications/#{other_notif.id}/read", headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
