module Auth
  class ResetPassword
    include Interactor

    def call
      if context.token.blank?
        return context.fail!(error: "Reset token is missing.")
      end

      user = Auth::User.find_by(reset_password_token: context.token)

      if user.nil? || !user.reset_token_valid?
        return context.fail!(error: "Reset token is invalid or has expired.")
      end

      user.password = context.password
      user.password_confirmation = context.password_confirmation

      if user.save
        user.refresh_tokens.destroy_all
        user.clear_reset_token!
        context.user = user
      else
        context.fail!(
          error: user.errors.full_messages.to_sentence,
          details: user.errors.messages
        )
      end
    end
  end
end
