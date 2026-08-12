module Groups
  class DestroyGroup
    include Interactor

    def call
      group = context.group
      user = context.user

      membership = group.memberships.find_by(user: user)

      if membership.nil? || membership.role != "owner"
        context.fail!(
          error: "You are not authorized to delete this group.",
          code: "unauthorized"
        )
      end

      if group.destroy
        context.group = group
      else
        context.fail!(
          error: "Failed to delete group.",
          code: "destroy_failed"
        )
      end
    end
  end
end
