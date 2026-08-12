module Auth
  class SessionsController < ApplicationController
    allow_unauthenticated_access only: [ :create, :refresh, :destroy ]

    def create
      result = Auth::LoginUser.call(login_params)

      if result.success?
        render json: {
          user: {
            id: result.user.id,
            email: result.user.email,
            display_name: result.user.display_name
          },
          access_token: result.access_token,
          refresh_token: result.refresh_token
        }, status: :ok
      else
        render json: { error: result.error, code: "login_failed" }, status: :unauthorized
      end
    end

    def refresh
      refresh_token = params[:refresh_token] || request.headers["X-Refresh-Token"]
      result = Auth::RefreshSession.call(refresh_token: refresh_token)

      if result.success?
        render json: {
          access_token: result.access_token,
          refresh_token: result.refresh_token
        }, status: :ok
      else
        render json: { error: result.error, code: "refresh_failed" }, status: :unauthorized
      end
    end

    def destroy
      refresh_token = params[:refresh_token] || request.headers["X-Refresh-Token"]
      result = Auth::LogoutUser.call(refresh_token: refresh_token)

      if result.success?
        render json: { message: "Successfully logged out." }, status: :ok
      else
        render json: { error: result.error, code: "logout_failed" }, status: :bad_request
      end
    end

    private

    def login_params
      if params[:session].present?
        params.require(:session).permit(:email, :password)
      else
        params.permit(:email, :password)
      end
    end
  end
end
