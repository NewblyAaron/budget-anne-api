module Groups
  class GroupMembershipsController < ApplicationController
    def index
      group = current_group(params[:group_id])
      memberships_data = group.memberships.includes(:user).map do |membership|
        {
          id: membership.id,
          role: membership.role,
          user: {
            id: membership.user.id,
            email: membership.user.email,
            display_name: membership.user.display_name
          },
          created_at: membership.created_at
        }
      end

      render json: memberships_data, status: :ok
    end

    def create
      group = current_group(params[:group_id])
      result = Groups::AddMember.call(
        group: group,
        user: current_user,
        email: params[:email]
      )

      if result.success?
        render json: {
          id: result.membership.id,
          role: result.membership.role,
          user: {
            id: result.membership.user.id,
            email: result.membership.user.email,
            display_name: result.membership.user.display_name
          },
          created_at: result.membership.created_at
        }, status: :created
      elsif result.code == "unauthorized"
        render json: { error: result.error, code: result.code }, status: :forbidden
      elsif result.code == "user_not_found"
        render json: { error: result.error, code: result.code }, status: :not_found
      else
        render json: {
          error: result.error,
          details: result.details,
          code: "add_member_failed"
        }, status: :unprocessable_entity
      end
    end

    def destroy
      group = current_group(params[:group_id])
      result = Groups::RemoveMember.call(
        group: group,
        user: current_user,
        membership_id: params[:id]
      )

      if result.success?
        render json: { message: "Member successfully removed." }, status: :ok
      elsif result.code == "unauthorized"
        render json: { error: result.error, code: result.code }, status: :forbidden
      elsif result.code == "membership_not_found"
        render json: { error: result.error, code: result.code }, status: :not_found
      else
        render json: {
          error: result.error,
          code: "remove_member_failed"
        }, status: :unprocessable_entity
      end
    end
  end
end
