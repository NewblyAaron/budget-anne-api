class AuthMailer < ApplicationMailer
  def password_reset(user, token)
    @user = user
    @token = token
    @frontend_url = ENV["FRONTEND_URL"] || "http://localhost:5173"
    @reset_url = "#{@frontend_url}/reset-password?token=#{@token}"

    mail(to: @user.email, subject: "Reset your Budget Anne password")
  end
end
