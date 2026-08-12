module Auth
  module Authenticatable
    extend ActiveSupport::Concern
    include JwtHelper

    included do
      before_action :require_authentication
    end

    class_methods do
      def allow_unauthenticated_access(**options)
        skip_before_action :require_authentication, **options
      end
    end

    def current_user
      @current_user
    end

    def current_group(group_id = nil)
      g_id = [ group_id, params[:group_id], request.headers["X-Group-Id"] ].compact_blank.first
      raise ActiveRecord::RecordNotFound, "Group not found" if g_id.blank?

      @current_group ||= current_user.groups.find(g_id)
    end

    private

    def require_authentication
      authenticate_user! || request_authentication
    end

    def authenticate_user!
      token = request.headers["Authorization"]&.split(" ")&.last
      return nil if token.blank?

      payload = decode_token(token).first

      if payload["type"] != "access"
        raise JWT::DecodeError, "Invalid token type"
      end

      @current_user = Auth::User.find_by(id: payload["user_id"])
      @current_user
    rescue JWT::ExpiredSignature
      render json: { error: "Your token has expired.", code: "expired_token" }, status: :unauthorized
    rescue JWT::DecodeError
      render json: { error: "Invalid token.", code: "invalid_token" }, status: :unauthorized
    end

    def request_authentication
      render json: { error: "You must be logged in to access this content.", code: "forbidden" }, status: :forbidden
    end
  end
end
