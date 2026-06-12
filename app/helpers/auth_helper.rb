module AuthHelper
  def access_payload(user)
    base_payload(user).merge(exp: 15.minutes.from_now.to_i, type: "access")
  end

  def refresh_payload(user)
    base_payload(user).merge(exp: 7.days.from_now.to_i, type: "refresh")
  end

  private

  def base_payload(user)
    { user_id: user.id, jti: SecureRandom.uuid }
  end
end
