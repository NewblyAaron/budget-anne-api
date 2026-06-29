FactoryBot.define do
  factory :membership do
    association :user
    association :group
    role { "member" }
  end
end
