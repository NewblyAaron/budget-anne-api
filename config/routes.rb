Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  scope :auth do
    post "signup", to: "auth/registrations#create"
    post "login", to: "auth/sessions#create"
    post "refresh", to: "auth/sessions#refresh"
    delete "logout", to: "auth/sessions#destroy"
    post "password/forgot", to: "auth/passwords#forgot"
    post "password/reset", to: "auth/passwords#reset"
  end

  resources :groups, only: [ :index, :show, :create, :update, :destroy ] do
    resources :memberships, only: [ :create, :destroy ], controller: "group_memberships"
    get :members, to: "group_memberships#index"
    resources :accounts, only: [ :index, :show, :create, :update, :destroy ]
    resources :categories, only: [ :index, :show, :create, :update, :destroy ]
    resources :transactions, only: [ :index, :show, :create, :update, :destroy ]
  end
end
