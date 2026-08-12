module Groups
  class RemoveMember
    include Interactor

    def call
      group = context.group
      user = context.user
      membership_id = context.membership_id

      # 1. Find the target membership
      target_membership = group.memberships.find_by(id: membership_id)
      if target_membership.nil?
        context.fail!(
          error: "Membership not found in this group.",
          code: "membership_not_found"
        )
      end

      # 2. Prevent removing the owner
      if target_membership.role == "owner"
        context.fail!(
          error: "Group owner cannot be removed. You must delete the group instead.",
          code: "cannot_remove_owner"
        )
      end

      # 3. Authorize the action
      # Requestor must be either:
      # - The owner of the group
      # - The member themselves (leaving the group)
      requestor_membership = group.memberships.find_by(user: user)
      is_owner = requestor_membership&.role == "owner"
      is_self = target_membership.user_id == user.id

      unless is_owner || is_self
        context.fail!(
          error: "You are not authorized to remove this member.",
          code: "unauthorized"
        )
      end

      # 4. Destroy membership
      if target_membership.destroy
        context.membership = target_membership
      else
        context.fail!(
          error: "Failed to remove member.",
          code: "remove_failed"
        )
      end
    end
  end
end
