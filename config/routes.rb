Rails.application.routes.draw do
  # Reveal health status on /up
  get "up" => "rails/health#show", as: :rails_health_check

  scope :auth, module: :auth do
    post "signup", to: "registrations#create"
    post "login", to: "sessions#create"
    post "refresh", to: "sessions#refresh"
    delete "logout", to: "sessions#destroy"
    post "password/forgot", to: "passwords#forgot"
    post "password/reset", to: "passwords#reset"
  end

  scope module: :groups do
    resources :groups, only: [ :index, :show, :create, :update, :destroy ] do
      resources :memberships, only: [ :create, :destroy ], controller: "group_memberships"
      get :members, to: "group_memberships#index"
    end
  end

  scope "groups/:group_id" do
    resources :accounts, only: [ :index, :show, :create, :update, :destroy ], module: :accounts
    resources :categories, only: [ :index, :show, :create, :update, :destroy ], module: :categories
    resources :transactions, only: [ :index, :show, :create, :update, :destroy ], module: :transactions
    resources :recurring_transactions, path: "recurring-transactions", only: [ :index, :show, :create, :update, :destroy ], module: :recurring_transactions do
      collection do
        get :calendar
      end
      member do
        post :log
      end
    end
    resources :notifications, only: [ :index ], module: :notifications do
      member do
        patch :read
      end
    end
  end
end
