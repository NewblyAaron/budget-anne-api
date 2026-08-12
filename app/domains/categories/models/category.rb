# frozen_string_literal: true

module Categories
  class Category < ApplicationRecord
    self.table_name = "categories"

    belongs_to :group, class_name: "Groups::Group"

    validates :name, presence: true, uniqueness: { scope: :group_id, case_sensitive: false }
    validates :group_id, presence: true
  end
end
