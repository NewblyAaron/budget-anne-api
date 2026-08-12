FactoryBot.define do
  factory :group, class: "Groups::Group" do
    sequence(:name) { |n| "Group #{n}" }
    currency { "PHP" }
    settings { {} }
  end
end
