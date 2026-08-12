# frozen_string_literal: true

module Categories
  class CreateCategory
    include Interactor

    def call
      ApplicationRecord.transaction do
        category = context.group.categories.new(name: context.name)

        if category.save
          context.category = category
        else
          context.fail!(
            error: category.errors.full_messages.to_sentence,
            details: category.errors.messages
          )
        end
      end
    end
  end
end
