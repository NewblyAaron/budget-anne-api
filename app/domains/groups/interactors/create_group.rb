module Groups
  class CreateGroup
    include Interactor

    DEFAULT_CATEGORIES = %w[Groceries Utilities Rent Salary].freeze

    def call
      ApplicationRecord.transaction do
        group = Groups::Group.new(
          name: context.name,
          currency: context.currency
        )

        if group.save
          membership = group.memberships.new(
            user: context.user,
            role: "owner"
          )

          if membership.save
            seed_categories!(group)
            context.group = group
          else
            context.fail!(
              error: membership.errors.full_messages.to_sentence,
              details: membership.errors.messages
            )
          end
        else
          context.fail!(
            error: group.errors.full_messages.to_sentence,
            details: group.errors.messages
          )
        end
      end
    end

    private

    def seed_categories!(group)
      DEFAULT_CATEGORIES.each do |name|
        category = group.categories.new(name: name)
        next if category.save

        context.fail!(
          error: category.errors.full_messages.to_sentence,
          details: category.errors.messages
        )
      end
    end
  end
end
