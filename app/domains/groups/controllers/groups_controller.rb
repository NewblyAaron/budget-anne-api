module Groups
  class GroupsController < ApplicationController
    def index
      groups_data = current_user.memberships.includes(:group).map do |membership|
        group = membership.group
        {
          id: group.id,
          name: group.name,
          currency: group.currency,
          settings: group.settings,
          role: membership.role,
          created_at: group.created_at,
          updated_at: group.updated_at
        }
      end

      render json: groups_data, status: :ok
    end

    def show
      group = current_group(params[:id])
      membership = group.memberships.find_by!(user: current_user)

      render json: {
        id: group.id,
        name: group.name,
        currency: group.currency,
        settings: group.settings,
        role: membership.role,
        created_at: group.created_at,
        updated_at: group.updated_at
      }, status: :ok
    end

    def create
      result = Groups::CreateGroup.call(
        user: current_user,
        name: create_params[:name],
        currency: create_params[:currency]
      )

      if result.success?
        render json: {
          id: result.group.id,
          name: result.group.name,
          currency: result.group.currency,
          settings: result.group.settings,
          role: "owner",
          created_at: result.group.created_at,
          updated_at: result.group.updated_at
        }, status: :created
      else
        render json: {
          error: result.error,
          details: result.details,
          code: "create_failed"
        }, status: :unprocessable_entity
      end
    end

    def update
      group = current_group(params[:id])
      interactor_args = { group: group, user: current_user }.merge(update_params.to_h.symbolize_keys)
      result = Groups::UpdateGroup.call(interactor_args)

      if result.success?
        membership = group.memberships.find_by!(user: current_user)
        render json: {
          id: result.group.id,
          name: result.group.name,
          currency: result.group.currency,
          settings: result.group.settings,
          role: membership.role,
          created_at: result.group.created_at,
          updated_at: result.group.updated_at
        }, status: :ok
      elsif result.code == "unauthorized"
        render json: { error: result.error, code: result.code }, status: :forbidden
      else
        render json: {
          error: result.error,
          details: result.details,
          code: "update_failed"
        }, status: :unprocessable_entity
      end
    end

    def destroy
      group = current_group(params[:id])
      result = Groups::DestroyGroup.call(
        group: group,
        user: current_user
      )

      if result.success?
        render json: { message: "Group successfully deleted." }, status: :ok
      elsif result.code == "unauthorized"
        render json: { error: result.error, code: result.code }, status: :forbidden
      else
        render json: { error: result.error, code: "delete_failed" }, status: :unprocessable_entity
      end
    end

    private

    def create_params
      params.permit(:name, :currency)
    end

    def update_params
      params.permit(:name, settings: {})
    end
  end
end
