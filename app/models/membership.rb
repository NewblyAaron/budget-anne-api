class Membership < ApplicationRecord
  ROLES = %w[owner member].freeze

  belongs_to :user
  belongs_to :group

  validates :role, presence: true, inclusion: { in: ROLES }
  validates :user_id, presence: true, uniqueness: { scope: :group_id }
  validates :group_id, presence: true
end
