module Groups
  class UpdateGroup
    include Interactor

    def call
      group = context.group
      user = context.user

      membership = group.memberships.find_by(user: user)

      if membership.nil? || membership.role != "owner"
        context.fail!(
          error: "You are not authorized to update this group.",
          code: "unauthorized"
        )
      end

      update_params = {}
      update_params[:name] = context.name if context.to_h.key?(:name)
      update_params[:settings] = context.settings if context.to_h.key?(:settings)

      if group.update(update_params)
        context.group = group
      else
        context.fail!(
          error: group.errors.full_messages.to_sentence,
          details: group.errors.messages
        )
      end
    end
  end
end
