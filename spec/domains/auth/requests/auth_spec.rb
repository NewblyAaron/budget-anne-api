require "rails_helper"

RSpec.describe "Authentication API", type: :request do
  let(:password) { "securepassword123" }
  let!(:user) { create(:user, email: "test@example.com", password: password, password_confirmation: password) }

  describe "POST /auth/signup" do
    let(:signup_params) do
      {
        display_name: "New User",
        email: "newuser@example.com",
        password: "newpassword123",
        password_confirmation: "newpassword123"
      }
    end

    context "with valid parameters" do
      it "creates a new user and returns tokens" do
        expect {
          post "/auth/signup", params: signup_params
        }.to change(Auth::User, :count).by(1)

        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["user"]["email"]).to eq("newuser@example.com")
        expect(json["access_token"]).to be_present
        expect(json["refresh_token"]).to be_present

        # Verify refresh token exists in DB
        created_user = Auth::User.find_by(email: "newuser@example.com")
        expect(created_user.refresh_tokens.count).to eq(1)
      end
    end

    context "with wrapped registration parameters" do
      it "creates a new user and returns tokens" do
        expect {
          post "/auth/signup", params: { registration: signup_params }
        }.to change(Auth::User, :count).by(1)
        expect(response).to have_http_status(:created)
      end
    end

    context "with invalid parameters" do
      it "returns validation errors" do
        post "/auth/signup", params: signup_params.merge(email: "invalid-email")
        expect(response).to have_http_status(:unprocessable_content)
        json = JSON.parse(response.body)
        expect(json["error"]).to include("Email is invalid")
      end

      it "returns validation errors for missing at sign" do
        post "/auth/signup", params: signup_params.merge(email: "invalidemail")
        expect(response).to have_http_status(:unprocessable_content)
        json = JSON.parse(response.body)
        expect(json["error"]).to include("Email is invalid")
      end
    end
  end

  describe "POST /auth/login" do
    context "with valid credentials" do
      it "logs in the user and returns tokens" do
        post "/auth/login", params: { email: "test@example.com", password: password }
        expect(response).to have_http_status(:ok)

        json = JSON.parse(response.body)
        expect(json["user"]["email"]).to eq("test@example.com")
        expect(json["access_token"]).to be_present
        expect(json["refresh_token"]).to be_present

        expect(user.refresh_tokens.count).to eq(1)
      end
    end

    context "with wrapped session credentials" do
      it "logs in the user and returns tokens" do
        post "/auth/login", params: { session: { email: "test@example.com", password: password } }
        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["access_token"]).to be_present
      end
    end

    context "with invalid credentials" do
      it "returns unauthorized status" do
        post "/auth/login", params: { email: "test@example.com", password: "wrongpassword" }
        expect(response).to have_http_status(:unauthorized)
        json = JSON.parse(response.body)
        expect(json["error"]).to eq("Invalid email or password.")
      end
    end
  end

  describe "POST /auth/refresh" do
    let(:refresh_payload) { { user_id: user.id, jti: SecureRandom.uuid, exp: 1.day.from_now.to_i, type: "refresh" } }
    let(:refresh_token) { JWT.encode(refresh_payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256") }

    before do
      user.refresh_tokens.create!(jti: refresh_payload[:jti], expires_at: Time.at(refresh_payload[:exp]))
    end

    context "with a valid refresh token" do
      it "rotates the refresh token and returns new tokens" do
        expect {
          post "/auth/refresh", params: { refresh_token: refresh_token }
        }.to change(Auth::RefreshToken, :count).by(0) # Old destroyed, new created => net change 0

        expect(response).to have_http_status(:ok)
        json = JSON.parse(response.body)
        expect(json["access_token"]).to be_present
        expect(json["refresh_token"]).to be_present

        # Verify old token is gone, new is created
        expect(Auth::RefreshToken.exists?(jti: refresh_payload[:jti])).to be false
      end
    end

    context "with an invalid refresh token" do
      it "returns unauthorized status" do
        post "/auth/refresh", params: { refresh_token: "invalidtoken" }
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "DELETE /auth/logout" do
    let(:refresh_payload) { { user_id: user.id, jti: SecureRandom.uuid, exp: 1.day.from_now.to_i, type: "refresh" } }
    let(:refresh_token) { JWT.encode(refresh_payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256") }

    before do
      user.refresh_tokens.create!(jti: refresh_payload[:jti], expires_at: Time.at(refresh_payload[:exp]))
    end

    context "with a valid refresh token" do
      it "logs out and destroys the refresh token" do
        expect {
          delete "/auth/logout", params: { refresh_token: refresh_token }
        }.to change(Auth::RefreshToken, :count).by(-1)

        expect(response).to have_http_status(:ok)
        expect(Auth::RefreshToken.exists?(jti: refresh_payload[:jti])).to be false
      end
    end

    context "with an invalid refresh token" do
      it "returns bad request status" do
        delete "/auth/logout", params: { refresh_token: "invalidtoken" }
        expect(response).to have_http_status(:bad_request)
      end
    end
  end

  describe "POST /auth/password/forgot" do
    context "when email exists" do
      it "sends a password reset email" do
        expect {
          post "/auth/password/forgot", params: { email: "test@example.com" }
        }.to have_enqueued_mail(AuthMailer, :password_reset)

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to include("you will receive a password reset link shortly")
        expect(user.reload.reset_password_token).to be_present
      end
    end

    context "when email does not exist" do
      it "still returns success to prevent email enumeration" do
        expect {
          post "/auth/password/forgot", params: { email: "nonexistent@example.com" }
        }.not_to have_enqueued_mail(AuthMailer, :password_reset)

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to include("you will receive a password reset link shortly")
      end
    end
  end

  describe "POST /auth/password/reset" do
    let(:reset_token) { user.generate_reset_token! }

    context "with a valid token and password params" do
      it "updates the user password and revokes active sessions" do
        user.refresh_tokens.create!(jti: "some-session", expires_at: 1.day.from_now)

        post "/auth/password/reset", params: {
          token: reset_token,
          password: "newsecurepassword123",
          password_confirmation: "newsecurepassword123"
        }

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to include("reset successfully")

        # Verify password updated
        expect(user.reload.authenticate("newsecurepassword123")).to be_truthy
        # Verify reset token cleared
        expect(user.reset_password_token).to be_nil
        # Verify active sessions revoked
        expect(user.refresh_tokens.count).to eq(0)
      end
    end

    context "with an expired token" do
      it "returns unprocessable entity" do
        token = reset_token
        user.update!(reset_password_sent_at: 3.hours.ago)

        post "/auth/password/reset", params: {
          token: token,
          password: "newsecurepassword123",
          password_confirmation: "newsecurepassword123"
        }

        expect(response).to have_http_status(:unprocessable_content)
        expect(JSON.parse(response.body)["error"]).to include("expired")
      end
    end
  end
end
