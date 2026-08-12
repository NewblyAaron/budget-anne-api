module Auth
  class PasswordsController < ApplicationController
    allow_unauthenticated_access only: [ :forgot, :reset ]

    def forgot
      result = Auth::RequestPasswordReset.call(email: params[:email])

      # Always return success to prevent email enumeration
      render json: {
        message: "If your email exists in our system, you will receive a password reset link shortly."
      }, status: :ok
    end

    def reset
      result = Auth::ResetPassword.call(
        token: params[:token],
        password: params[:password],
        password_confirmation: params[:password_confirmation]
      )

      if result.success?
        render json: { message: "Your password has been reset successfully." }, status: :ok
      else
        render json: {
          error: result.error,
          details: result.details,
          code: "password_reset_failed"
        }, status: :unprocessable_entity
      end
    end
  end
end
