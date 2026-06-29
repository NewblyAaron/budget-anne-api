FactoryBot.define do
  factory :group do
    sequence(:name) { |n| "Group #{n}" }
    currency { "PHP" }
    settings { {} }
  end
end
