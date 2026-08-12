FactoryBot.define do
  factory :membership, class: "Groups::Membership" do
    association :user
    association :group
    role { "member" }
  end
end
