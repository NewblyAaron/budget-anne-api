module Auth
  class RegistrationsController < ApplicationController
    allow_unauthenticated_access only: [ :create ]

    def create
      result = Auth::SignupUser.call(signup_params)

      if result.success?
        render json: {
          user: {
            id: result.user.id,
            email: result.user.email,
            display_name: result.user.display_name
          },
          access_token: result.access_token,
          refresh_token: result.refresh_token
        }, status: :created
      else
        render json: {
          error: result.error,
          details: result.details,
          code: "signup_failed"
        }, status: :unprocessable_entity
      end
    end

    private

    def signup_params
      if params[:registration].present?
        params.require(:registration).permit(:display_name, :email, :password, :password_confirmation)
      else
        params.permit(:display_name, :email, :password, :password_confirmation)
      end
    end
  end
end
