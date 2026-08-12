module Auth
  class RefreshToken < ApplicationRecord
    self.table_name = "refresh_tokens"

    belongs_to :user, class_name: "Auth::User"

    validates :jti, presence: true, uniqueness: true
    validates :expires_at, presence: true

    scope :expired, -> { where("expires_at < ?", Time.current) }
  end
end
