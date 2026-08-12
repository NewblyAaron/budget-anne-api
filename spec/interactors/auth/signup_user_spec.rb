require 'rails_helper'

RSpec.describe Auth::SignupUser, type: :interactor do
  describe '.call' do
    let(:valid_params) do
      {
        display_name: 'Test User',
        email: 'test@example.com',
        password: 'password123',
        password_confirmation: 'password123'
      }
    end

    context 'with valid parameters' do
      it 'succeeds' do
        context = Auth::SignupUser.call(valid_params)
        expect(context).to be_a_success
      end

      it 'creates a user' do
        expect {
          Auth::SignupUser.call(valid_params)
        }.to change(Auth::User, :count).by(1)
      end

      it 'provides tokens and sets up a session' do
        context = Auth::SignupUser.call(valid_params)
        expect(context.access_token).to be_present
        expect(context.refresh_token).to be_present
        expect(context.user.refresh_tokens.count).to eq(1)
      end
    end

    context 'with invalid parameters' do
      it 'fails and returns errors' do
        context = Auth::SignupUser.call(valid_params.merge(email: 'invalid'))
        expect(context).to be_a_failure
        expect(context.error).to include('Email is invalid')
        expect(context.details).to be_present
      end
    end
  end
end
