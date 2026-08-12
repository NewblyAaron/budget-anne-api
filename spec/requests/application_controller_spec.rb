require 'rails_helper'

RSpec.describe "ApplicationController Exceptions", type: :request do
  before(:all) do
    Rails.application.routes.draw do
      get "test_not_found" => "test#not_found"
      get "test_invalid" => "test#invalid"
      get "test_missing" => "test#missing"
      get "test_auth" => "test#auth"
      get "test_current_group" => "test#current_group_test"
    end

    class TestController < ApplicationController
      def not_found
        raise ActiveRecord::RecordNotFound, 'Test error'
      end

      def invalid
        user = Auth::User.new
        user.errors.add(:base, 'Test invalid')
        raise ActiveRecord::RecordInvalid.new(user)
      end

      def missing
        raise ActionController::ParameterMissing, 'test_param'
      end

      def auth
        render plain: 'success'
      end

      def current_group_test
        render json: { id: current_group.id }
      end
    end
  end

  after(:all) do
    Rails.application.reload_routes!
    Object.send(:remove_const, :TestController)
  end

  describe 'Authentication concern' do
    context 'when not authenticated' do
      it 'returns forbidden' do
        get '/test_auth'
        expect(response).to have_http_status(:forbidden)
        expect(JSON.parse(response.body)['code']).to eq('forbidden')
      end
    end

    context 'when token is missing or nil' do
      it 'returns forbidden' do
        get '/test_auth', headers: { 'Authorization' => '' }
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'when token is expired' do
      it 'returns expired_token' do
        payload = { 'user_id' => 1, 'type' => 'access', 'exp' => 1.day.ago.to_i }
        token = JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
        get '/test_auth', headers: { 'Authorization' => "Bearer #{token}" }
        expect(response).to have_http_status(:unauthorized)
        expect(JSON.parse(response.body)['code']).to eq('expired_token')
      end
    end

    context 'when token is invalid' do
      it 'returns invalid_token' do
        get '/test_auth', headers: { 'Authorization' => 'Bearer invalid.token.here' }
        expect(response).to have_http_status(:unauthorized)
        expect(JSON.parse(response.body)['code']).to eq('invalid_token')
      end
    end

    context 'when token type is not access' do
      it 'returns invalid_token' do
        payload = { 'user_id' => 1, 'type' => 'refresh', 'exp' => 1.day.from_now.to_i }
        token = JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
        get '/test_auth', headers: { 'Authorization' => "Bearer #{token}" }
        expect(response).to have_http_status(:unauthorized)
        expect(JSON.parse(response.body)['error']).to eq('Invalid token.')
      end
    end

    context 'when valid access token is provided' do
      let(:user) { create(:user) }
      it 'succeeds' do
        payload = { 'user_id' => user.id, 'type' => 'access', 'exp' => 1.day.from_now.to_i }
        token = JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
        get '/test_auth', headers: { 'Authorization' => "Bearer #{token}" }
        expect(response).to have_http_status(:ok)
        expect(response.body).to eq('success')
      end
    end
  end

  describe 'ErrorHandling concern' do
    let(:user) { create(:user) }
    let(:token) do
      payload = { 'user_id' => user.id, 'type' => 'access', 'exp' => 1.day.from_now.to_i }
      JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
    end
    let(:headers) { { 'Authorization' => "Bearer #{token}" } }

    it 'handles ActiveRecord::RecordNotFound' do
      get '/test_not_found', headers: headers
      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)['code']).to eq('not_found')
    end

    it 'handles ActiveRecord::RecordInvalid' do
      get '/test_invalid', headers: headers
      expect(response).to have_http_status(:unprocessable_content)
      expect(JSON.parse(response.body)['code']).to eq('validation_failed')
    end

    it 'handles ActionController::ParameterMissing' do
      get '/test_missing', headers: headers
      expect(response).to have_http_status(:bad_request)
      expect(JSON.parse(response.body)['code']).to eq('parameter_missing')
    end
  end

  describe 'current_group helper' do
    let(:user) { create(:user) }
    let(:group) { create(:group) }
    let(:token) do
      payload = { 'user_id' => user.id, 'type' => 'access', 'exp' => 1.day.from_now.to_i }
      JWT.encode(payload, ENV["JWT_SECRET_KEY"] || "development_secret_key_for_budget_anne_api_1234567890", "HS256")
    end
    let(:headers) { { 'Authorization' => "Bearer #{token}" } }

    before do
      create(:membership, group: group, user: user, role: 'member')
    end

    it 'returns group using parameter fallback' do
      get '/test_current_group', params: { group_id: group.id }, headers: headers
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)['id']).to eq(group.id)
    end

    it 'returns group using header fallback' do
      get '/test_current_group', headers: headers.merge('X-Group-Id' => group.id.to_s)
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)['id']).to eq(group.id)
    end

    it 'fails when no group_id is provided' do
      get '/test_current_group', headers: headers
      expect(response).to have_http_status(:not_found)
    end
  end
end
