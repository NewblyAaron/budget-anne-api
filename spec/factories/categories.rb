# frozen_string_literal: true

FactoryBot.define do
  factory :category, class: "Categories::Category" do
    sequence(:name) { |n| "Category #{n}" }
    association :group

    trait :groceries do
      name { "Groceries" }
    end

    trait :utilities do
      name { "Utilities" }
    end

    trait :rent do
      name { "Rent" }
    end

    trait :salary do
      name { "Salary" }
    end
  end
end
