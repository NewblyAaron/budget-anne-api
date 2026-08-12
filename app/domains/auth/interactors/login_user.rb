module Auth
  class LoginUser
    include Interactor
    include JwtHelper
    include AuthHelper

    def call
      user = Auth::User.find_by(email: context.email&.strip&.downcase)

      if user&.authenticate(context.password)
        access_token = encode_token(access_payload(user))
        refresh_payload_data = refresh_payload(user)
        refresh_token = encode_token(refresh_payload_data)

        user.refresh_tokens.create!(
          jti: refresh_payload_data[:jti],
          expires_at: Time.at(refresh_payload_data[:exp])
        )

        context.user = user
        context.access_token = access_token
        context.refresh_token = refresh_token
      else
        context.fail!(error: "Invalid email or password.")
      end
    end
  end
end
