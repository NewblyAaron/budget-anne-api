module Groups
  class Membership < ApplicationRecord
    self.table_name = "memberships"

    ROLES = %w[owner member].freeze

    belongs_to :user, class_name: "Auth::User"
    belongs_to :group, class_name: "Groups::Group"

    validates :role, presence: true, inclusion: { in: ROLES }
    validates :user_id, presence: true, uniqueness: { scope: :group_id }
    validates :group_id, presence: true
  end
end
