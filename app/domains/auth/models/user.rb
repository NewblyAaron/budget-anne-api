module Auth
  class User < ApplicationRecord
    self.table_name = "users"

    has_secure_password

    has_many :refresh_tokens, class_name: "Auth::RefreshToken", foreign_key: "user_id", dependent: :destroy
    has_many :memberships, class_name: "Groups::Membership", foreign_key: "user_id", dependent: :destroy
    has_many :groups, through: :memberships, class_name: "Groups::Group"
    has_many :transactions, class_name: "Transactions::Transaction", foreign_key: "user_id", dependent: :destroy
    has_many :recurring_transactions, class_name: "RecurringTransactions::RecurringTransaction", foreign_key: "user_id", dependent: :destroy
    has_many :notifications, class_name: "Notifications::Notification", foreign_key: "user_id", dependent: :destroy

    before_validation :normalize_email

    validates :display_name, presence: true
    validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
    validates :password, length: { minimum: 8 }, allow_nil: true

    # Generate and save a secure password reset token
    def generate_reset_token
      raw_token = SecureRandom.hex(20)
      return nil unless update(reset_password_token: raw_token, reset_password_sent_at: Time.current)

      raw_token
    end

    def generate_reset_token!
      raw_token = SecureRandom.hex(20)
      update!(
        reset_password_token: raw_token,
        reset_password_sent_at: Time.current
      )
      raw_token
    end

    # Check if password reset token is still valid (e.g. within 2 hours)
    def reset_token_valid?
      reset_password_sent_at.present? && reset_password_sent_at >= 2.hours.ago
    end

    # Clear password reset fields
    def clear_reset_token
      update(
        reset_password_token: nil,
        reset_password_sent_at: nil
      )
    end

    def clear_reset_token!
      update!(
        reset_password_token: nil,
        reset_password_sent_at: nil
      )
    end

    private

    def normalize_email
      self.email = email.to_s.strip.downcase if email.present?
    end
  end
end
