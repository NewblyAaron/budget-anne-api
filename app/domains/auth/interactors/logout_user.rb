module Auth
  class LogoutUser
    include Interactor
    include JwtHelper

    def call
      if context.refresh_token.blank?
        return context.fail!(error: "Refresh token is missing.")
      end

      begin
        payload, _header = decode_token(context.refresh_token)
      rescue JWT::DecodeError
        return context.fail!(error: "Invalid token.")
      end

      if payload["type"] != "refresh"
        return context.fail!(error: "Invalid token type.")
      end

      db_token = Auth::RefreshToken.find_by(jti: payload["jti"])
      if db_token
        db_token.destroy
      else
        context.fail!(error: "Token not found or already logged out.")
      end
    end
  end
end
