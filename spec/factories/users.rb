FactoryBot.define do
  factory :user, class: "Auth::User" do
    sequence(:display_name) { |n| "user_#{n}" }
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "password" }
    password_confirmation { "password" }
  end
end
