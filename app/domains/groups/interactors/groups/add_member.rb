module Groups
  class AddMember
    include Interactor

    def call
      group = context.group
      user = context.user
      email = context.email

      # 1. Authorize requesting user (must be group owner)
      requestor_membership = group.memberships.find_by(user: user)
      if requestor_membership.nil? || requestor_membership.role != "owner"
        context.fail!(
          error: "You are not authorized to add members to this group.",
          code: "unauthorized"
        )
      end

      if email.blank?
        context.fail!(
          error: "Email is required.",
          code: "missing_email"
        )
      end

      # 2. Find invitee user by email
      invitee = Auth::User.find_by(email: email.to_s.strip.downcase)
      if invitee.nil?
        context.fail!(
          error: "User not found with this email.",
          code: "user_not_found"
        )
      end

      # 3. Create membership
      membership = group.memberships.new(user: invitee, role: "member")

      if membership.save
        context.membership = membership
      else
        context.fail!(
          error: membership.errors.full_messages.to_sentence,
          details: membership.errors.messages,
          code: "membership_failed"
        )
      end
    end
  end
end
