# frozen_string_literal: true

module Notifications
  class NotificationsController < ApplicationController
    def index
      notifications = current_group.notifications.where(user_id: current_user.id).order(created_at: :desc)
      render json: notifications.map { |n| notification_json(n) }, status: :ok
    end

    def read
      notification = current_group.notifications.where(user_id: current_user.id).find(params[:id])
      notification.mark_as_read!
      render json: notification_json(notification), status: :ok
    end

    private

    def notification_json(notification)
      {
        id: notification.id,
        title: notification.title,
        message: notification.message,
        due_date: notification.due_date,
        read_at: notification.read_at,
        recurring_transaction_id: notification.recurring_transaction_id,
        user_id: notification.user_id,
        group_id: notification.group_id,
        created_at: notification.created_at,
        updated_at: notification.updated_at
      }
    end
  end
end
