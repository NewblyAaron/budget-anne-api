require "rails_helper"

RSpec.describe Groups::DestroyGroup, type: :interactor do
  describe ".call" do
    let(:owner) { create(:user) }
    let(:member) { create(:user) }
    let(:non_member) { create(:user) }
    let(:group) { create(:group) }

    before do
      create(:membership, group: group, user: owner, role: "owner")
      create(:membership, group: group, user: member, role: "member")
    end

    context "when user is the owner" do
      it "destroys the group, all its memberships, and associated categories" do
        create(:category, group: group, name: "Entertainment")
        create(:category, group: group, name: "Food")

        expect {
          context = Groups::DestroyGroup.call(group: group, user: owner)
          expect(context).to be_a_success
        }.to change(Groups::Group, :count).by(-1)
         .and change(Groups::Membership, :count).by(-2)
         .and change(Categories::Category, :count).by(-2)
      end

      it "fails if destroy fails" do
        allow(group).to receive(:destroy).and_return(false)

        context = Groups::DestroyGroup.call(group: group, user: owner)
        expect(context).to be_a_failure
        expect(context.error).to eq("Failed to delete group.")
        expect(context.code).to eq("destroy_failed")
      end
    end

    context "when user is a member but not the owner" do
      it "fails with unauthorized" do
        expect {
          context = Groups::DestroyGroup.call(group: group, user: member)
          expect(context).to be_a_failure
          expect(context.error).to eq("You are not authorized to delete this group.")
          expect(context.code).to eq("unauthorized")
        }.not_to change(Groups::Group, :count)
      end
    end

    context "when user is not a member" do
      it "fails with unauthorized" do
        expect {
          context = Groups::DestroyGroup.call(group: group, user: non_member)
          expect(context).to be_a_failure
          expect(context.error).to eq("You are not authorized to delete this group.")
          expect(context.code).to eq("unauthorized")
        }.not_to change(Groups::Group, :count)
      end
    end
  end
end
