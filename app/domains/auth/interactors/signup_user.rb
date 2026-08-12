module Auth
  class SignupUser
    include Interactor
    include JwtHelper
    include AuthHelper

    def call
      user = Auth::User.new(
        display_name: context.display_name,
        email: context.email,
        password: context.password,
        password_confirmation: context.password_confirmation
      )

      if user.save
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
        context.fail!(
          error: user.errors.full_messages.to_sentence,
          details: user.errors.messages
        )
      end
    end
  end
end
