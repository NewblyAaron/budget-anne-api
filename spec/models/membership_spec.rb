require "rails_helper"

RSpec.describe Groups::Membership, type: :model do
  describe "associations" do
    it { should belong_to(:user) }
    it { should belong_to(:group) }
  end

  describe "validations" do
    subject { build(:membership) }

    it { should validate_presence_of(:role) }
    it { should validate_inclusion_of(:role).in_array(%w[owner member]) }
    it { should validate_presence_of(:user_id) }
    it { should validate_presence_of(:group_id) }
    it { should validate_uniqueness_of(:user_id).scoped_to(:group_id) }
  end
end
