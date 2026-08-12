require 'rails_helper'

RSpec.describe Auth::RefreshSession, type: :interactor do
  let(:user) { create(:user) }
  let(:payload) { { "user_id" => user.id, "jti" => SecureRandom.uuid, "exp" => 1.day.from_now.to_i, "type" => "refresh" } }
  let(:refresh_token) { JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256") }

  before do
    user.refresh_tokens.create!(jti: payload["jti"], expires_at: Time.at(payload["exp"]))
  end

  describe '.call' do
    context 'when valid refresh token is provided' do
      it 'succeeds and provides new tokens' do
        context = Auth::RefreshSession.call(refresh_token: refresh_token)
        expect(context).to be_a_success
        expect(context.access_token).to be_present
        expect(context.refresh_token).to be_present
      end

      it 'replaces the old token in database' do
        expect {
          Auth::RefreshSession.call(refresh_token: refresh_token)
        }.to change(Auth::RefreshToken, :count).by(0)
        expect(Auth::RefreshToken.exists?(jti: payload["jti"])).to be false
      end
    end

    context 'when refresh token is missing' do
      it 'fails' do
        context = Auth::RefreshSession.call(refresh_token: '')
        expect(context).to be_a_failure
        expect(context.error).to eq("Refresh token is missing.")
      end
    end

    context 'when token is expired' do
      let(:payload) { { "user_id" => user.id, "jti" => SecureRandom.uuid, "exp" => 1.minute.ago.to_i, "type" => "refresh" } }
      it 'fails' do
        context = Auth::RefreshSession.call(refresh_token: refresh_token)
        expect(context).to be_a_failure
        expect(context.error).to eq("Refresh token has expired.")
      end
    end

    context 'when token is invalid (decode error)' do
      it 'fails' do
        context = Auth::RefreshSession.call(refresh_token: 'invalid_token')
        expect(context).to be_a_failure
        expect(context.error).to eq("Invalid refresh token.")
      end
    end

    context 'when token type is not refresh' do
      let(:payload) { { "user_id" => user.id, "jti" => SecureRandom.uuid, "exp" => 1.day.from_now.to_i, "type" => "access" } }
      it 'fails' do
        context = Auth::RefreshSession.call(refresh_token: refresh_token)
        expect(context).to be_a_failure
        expect(context.error).to eq("Invalid token type.")
      end
    end

    context 'when token does not exist in database' do
      it 'fails and does not destroy anything since token is nil' do
        Auth::RefreshToken.destroy_all
        context = Auth::RefreshSession.call(refresh_token: refresh_token)
        expect(context).to be_a_failure
        expect(context.error).to eq("Refresh token is invalid or expired.")
      end
    end

    context 'when token exists but is expired in database' do
      it 'fails and destroys the expired token' do
        db_token = Auth::RefreshToken.find_by(jti: payload["jti"])
        db_token.update!(expires_at: 1.minute.ago)

        expect {
          context = Auth::RefreshSession.call(refresh_token: refresh_token)
          expect(context).to be_a_failure
          expect(context.error).to eq("Refresh token is invalid or expired.")
        }.to change(Auth::RefreshToken, :count).by(-1)
      end
    end
  end
end
