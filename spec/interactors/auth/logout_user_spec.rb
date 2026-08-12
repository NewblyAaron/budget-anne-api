require 'rails_helper'

RSpec.describe Auth::LogoutUser, type: :interactor do
  let(:user) { create(:user) }
  let(:payload) { { "user_id" => user.id, "jti" => SecureRandom.uuid, "exp" => 1.day.from_now.to_i, "type" => "refresh" } }
  let(:refresh_token) { JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256") }

  before do
    user.refresh_tokens.create!(jti: payload["jti"], expires_at: Time.at(payload["exp"]))
  end

  describe '.call' do
    context 'when refresh token is present and valid' do
      it 'succeeds' do
        context = Auth::LogoutUser.call(refresh_token: refresh_token)
        expect(context).to be_a_success
      end

      it 'destroys the refresh token' do
        expect {
          Auth::LogoutUser.call(refresh_token: refresh_token)
        }.to change(Auth::RefreshToken, :count).by(-1)
      end
    end

    context 'when refresh token is missing' do
      it 'fails' do
        context = Auth::LogoutUser.call(refresh_token: nil)
        expect(context).to be_a_failure
        expect(context.error).to eq("Refresh token is missing.")
      end
    end

    context 'when refresh token is invalid (decode error)' do
      it 'fails' do
        context = Auth::LogoutUser.call(refresh_token: 'invalid_token')
        expect(context).to be_a_failure
        expect(context.error).to eq("Invalid token.")
      end
    end

    context 'when token type is not refresh' do
      let(:payload) { { "user_id" => user.id, "jti" => SecureRandom.uuid, "exp" => 1.day.from_now.to_i, "type" => "access" } }
      it 'fails' do
        context = Auth::LogoutUser.call(refresh_token: refresh_token)
        expect(context).to be_a_failure
        expect(context.error).to eq("Invalid token type.")
      end
    end

    context 'when token is not found in database' do
      it 'fails' do
        Auth::RefreshToken.destroy_all
        context = Auth::LogoutUser.call(refresh_token: refresh_token)
        expect(context).to be_a_failure
        expect(context.error).to eq("Token not found or already logged out.")
      end
    end
  end
end
