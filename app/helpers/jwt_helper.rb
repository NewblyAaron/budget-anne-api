module JwtHelper
  def encode_token(payload)
    JWT.encode(payload, jwt_secret, "HS256")
  end

  def decode_token(token, options = {})
    verify = options.fetch(:verification, true)
    JWT.decode(token, jwt_secret, verify, algorithm: "HS256")
  end

  private

  def jwt_secret
    ENV["JWT_SECRET_KEY"] || raise("JWT_SECRET_KEY is not set!")
  end
end
