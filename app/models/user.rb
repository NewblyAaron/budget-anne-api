class User < ApplicationRecord
  has_secure_password

  has_many :refresh_tokens, dependent: :destroy
  has_many :memberships, dependent: :destroy
  has_many :groups, through: :memberships
  has_many :transactions, dependent: :destroy

  before_validation :normalize_email

  validates :display_name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true

  # Generate and save a secure password reset token
  def generate_reset_token!
    raw_token = SecureRandom.hex(20)
    # Store token as-is for simplicity, or hash it if high security is desired
    # We will use raw string token.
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
