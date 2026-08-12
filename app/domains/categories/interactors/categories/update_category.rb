# frozen_string_literal: true

module Categories
  class UpdateCategory
    include Interactor

    def call
      ApplicationRecord.transaction do
        category = context.category

        unless category.update(name: context.name)
          context.fail!(
            error: category.errors.full_messages.to_sentence,
            details: category.errors.messages
          )
        end
      end
    end
  end
end
