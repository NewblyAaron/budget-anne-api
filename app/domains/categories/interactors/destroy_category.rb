# frozen_string_literal: true

module Categories
  class DestroyCategory
    include Interactor

    def call
      ApplicationRecord.transaction do
        context.category.destroy!
      end
    end
  end
end
