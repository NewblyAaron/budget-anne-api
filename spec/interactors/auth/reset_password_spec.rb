require 'rails_helper'

RSpec.describe Auth::ResetPassword, type: :interactor do
  let(:user) { create(:user) }
  let(:token) { user.generate_reset_token! }

  describe '.call' do
    context 'when valid token and passwords provided' do
      it 'succeeds, updates password, clears token and revokes sessions' do
        user.refresh_tokens.create!(jti: "test", expires_at: 1.day.from_now)
        
        context = Auth::ResetPassword.call(
          token: token,
          password: 'newpassword123',
          password_confirmation: 'newpassword123'
        )

        expect(context).to be_a_success
        expect(context.user).to eq(user)
        expect(user.reload.authenticate('newpassword123')).to be_truthy
        expect(user.reset_password_token).to be_nil
        expect(user.refresh_tokens.count).to eq(0)
      end
    end

    context 'when token is missing' do
      it 'fails' do
        context = Auth::ResetPassword.call(token: '')
        expect(context).to be_a_failure
        expect(context.error).to eq("Reset token is missing.")
      end
    end

    context 'when token is invalid' do
      it 'fails' do
        context = Auth::ResetPassword.call(token: 'invalid_token')
        expect(context).to be_a_failure
        expect(context.error).to eq("Reset token is invalid or has expired.")
      end
    end

    context 'when user save fails' do
      it 'fails with validation error' do
        context = Auth::ResetPassword.call(
          token: token,
          password: 'short',
          password_confirmation: 'short'
        )
        expect(context).to be_a_failure
        expect(context.error).to include("Password is too short")
      end
    end
  end
end
