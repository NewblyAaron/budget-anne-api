# frozen_string_literal: true

module Categories
  class CategoriesController < ApplicationController
    before_action :require_owner!, only: [ :create, :update, :destroy ]

    def index
      group = current_group
      render json: group.categories.map { |category| category_json(category) }, status: :ok
    end

    def show
      render json: category_json(current_category), status: :ok
    end

    def create
      group = current_group
      result = Categories::CreateCategory.call(
        group: group,
        name: category_params[:name]
      )

      if result.success?
        render json: category_json(result.category), status: :created
      else
        render json: { error: result.error, details: result.details }, status: :unprocessable_content
      end
    end

    def update
      result = Categories::UpdateCategory.call(
        category: current_category,
        name: category_params[:name]
      )

      if result.success?
        render json: category_json(result.category), status: :ok
      else
        render json: { error: result.error, details: result.details }, status: :unprocessable_content
      end
    end

    def destroy
      Categories::DestroyCategory.call(category: current_category)
      render json: { message: "Category successfully deleted." }, status: :ok
    end

    private

    def require_owner!
      group = current_group
      membership = group.memberships.find_by!(user: current_user)
      return if membership.role == "owner"

      render json: { error: "You are not authorized to perform this action.", code: "forbidden" },
             status: :forbidden
    end

    def current_category
      current_group.categories.find(params[:id])
    end

    def category_params
      params.require(:category).permit(:name)
    end

    def category_json(category)
      {
        id: category.id,
        name: category.name,
        group_id: category.group_id,
        created_at: category.created_at,
        updated_at: category.updated_at
      }
    end
  end
end
