require 'rails_helper'

RSpec.describe Auth::LoginUser, type: :interactor do
  let(:password) { 'secure123' }
  let(:user) { create(:user, email: 'test@example.com', password: password, password_confirmation: password) }
  let(:context) { Auth::LoginUser.call(email: user.email, password: password) }

  describe '.call' do
    context 'when given valid credentials' do
      it 'succeeds' do
        expect(context).to be_a_success
      end

      it 'provides the user' do
        expect(context.user).to eq(user)
      end

      it 'provides access and refresh tokens' do
        expect(context.access_token).to be_present
        expect(context.refresh_token).to be_present
      end

      it 'creates a refresh token in the database' do
        expect { context }.to change(Auth::RefreshToken, :count).by(1)
      end
    end

    context 'when given invalid credentials' do
      let(:context) { Auth::LoginUser.call(email: user.email, password: 'wrong') }

      it 'fails' do
        expect(context).to be_a_failure
      end

      it 'provides an error message' do
        expect(context.error).to eq('Invalid email or password.')
      end
    end

    context 'when user does not exist' do
      let(:context) { Auth::LoginUser.call(email: 'notfound@example.com', password: 'password') }

      it 'fails' do
        expect(context).to be_a_failure
      end

      it 'provides an error message' do
        expect(context.error).to eq('Invalid email or password.')
      end
    end

    context 'with blank or nil email or password' do
      it 'fails with nil email' do
        result = Auth::LoginUser.call(email: nil, password: password)
        expect(result).to be_a_failure
      end

      it 'fails with blank email' do
        result = Auth::LoginUser.call(email: '', password: password)
        expect(result).to be_a_failure
        expect(result.error).to eq('Invalid email or password.')
      end

      it 'fails with blank password' do
        result = Auth::LoginUser.call(email: user.email, password: '')
        expect(result).to be_a_failure
        expect(result.error).to eq('Invalid email or password.')
      end
    end
  end
end
