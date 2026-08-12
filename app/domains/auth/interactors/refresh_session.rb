module Auth
  class RefreshSession
    include Interactor
    include JwtHelper
    include AuthHelper

    def call
      if context.refresh_token.blank?
        context.fail!(error: "Refresh token is missing.")
      end

      begin
        payload, _header = decode_token(context.refresh_token)
      rescue JWT::ExpiredSignature
        return context.fail!(error: "Refresh token has expired.")
      rescue JWT::DecodeError
        return context.fail!(error: "Invalid refresh token.")
      end

      if payload["type"] != "refresh"
        return context.fail!(error: "Invalid token type.")
      end

      db_token = Auth::RefreshToken.find_by(jti: payload["jti"])

      if db_token.nil? || db_token.expires_at < Time.current
        db_token&.destroy
        return context.fail!(error: "Refresh token is invalid or expired.")
      end

      user = db_token.user
      db_token.destroy

      new_access_token = encode_token(access_payload(user))
      new_refresh_payload = refresh_payload(user)
      new_refresh_token = encode_token(new_refresh_payload)

      user.refresh_tokens.create!(
        jti: new_refresh_payload[:jti],
        expires_at: Time.at(new_refresh_payload[:exp])
      )

      context.access_token = new_access_token
      context.refresh_token = new_refresh_token
    end
  end
end
