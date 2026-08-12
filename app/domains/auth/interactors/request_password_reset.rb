module Auth
  class RequestPasswordReset
    include Interactor

    def call
      email = context.email.to_s.strip.downcase
      user = Auth::User.find_by(email: email)

      if user
        token = user.generate_reset_token!
        AuthMailer.password_reset(user, token).deliver_later
        context.user = user
        context.reset_token = token
      else
        # To prevent email enumeration, we return success even if user is not found.
        context.user = nil
      end
    end
  end
end
