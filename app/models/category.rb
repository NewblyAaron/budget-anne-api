# frozen_string_literal: true

class Category < ApplicationRecord
  belongs_to :group

  validates :name, presence: true, uniqueness: { scope: :group_id, case_sensitive: false }
  validates :group_id, presence: true
end
