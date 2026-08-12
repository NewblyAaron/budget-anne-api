# frozen_string_literal: true

require "rails_helper"

RSpec.describe Categories::Category, type: :model do
  describe "associations" do
    subject { build(:category) }

    it { is_expected.to belong_to(:group) }
  end

  describe "validations" do
    subject { build(:category) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:group_id) }
    it { is_expected.to validate_uniqueness_of(:name).scoped_to(:group_id).case_insensitive }
  end
end
