require "rails_helper"

RSpec.describe Groups::RemoveMember, type: :interactor do
  describe ".call" do
    let(:owner) { create(:user) }
    let(:member) { create(:user) }
    let(:other_member) { create(:user) }
    let(:non_member) { create(:user) }
    let(:group) { create(:group) }

    let!(:owner_membership) { create(:membership, group: group, user: owner, role: "owner") }
    let!(:member_membership) { create(:membership, group: group, user: member, role: "member") }
    let!(:other_membership) { create(:membership, group: group, user: other_member, role: "member") }

    context "when requesting user is the owner" do
      it "removes a member successfully" do
        expect {
          context = Groups::RemoveMember.call(
            group: group,
            user: owner,
            membership_id: member_membership.id
          )
          expect(context).to be_a_success
        }.to change(Groups::Membership, :count).by(-1)
      end

      it "fails to remove the owner themselves" do
        expect {
          context = Groups::RemoveMember.call(
            group: group,
            user: owner,
            membership_id: owner_membership.id
          )
          expect(context).to be_a_failure
          expect(context.error).to eq("Group owner cannot be removed. You must delete the group instead.")
          expect(context.code).to eq("cannot_remove_owner")
        }.not_to change(Groups::Membership, :count)
      end
    end

    context "when requesting user is a member" do
      it "can remove themselves (leave the group)" do
        expect {
          context = Groups::RemoveMember.call(
            group: group,
            user: member,
            membership_id: member_membership.id
          )
          expect(context).to be_a_success
        }.to change(Groups::Membership, :count).by(-1)
      end

      it "cannot remove another member" do
        expect {
          context = Groups::RemoveMember.call(
            group: group,
            user: member,
            membership_id: other_membership.id
          )
          expect(context).to be_a_failure
          expect(context.error).to eq("You are not authorized to remove this member.")
          expect(context.code).to eq("unauthorized")
        }.not_to change(Groups::Membership, :count)
      end
    end

    context "when requesting user is a non-member" do
      it "cannot remove a member" do
        expect {
          context = Groups::RemoveMember.call(
            group: group,
            user: non_member,
            membership_id: member_membership.id
          )
          expect(context).to be_a_failure
          expect(context.error).to eq("You are not authorized to remove this member.")
          expect(context.code).to eq("unauthorized")
        }.not_to change(Groups::Membership, :count)
      end
    end

    context "when membership does not exist in the group" do
      it "fails with membership not found" do
        context = Groups::RemoveMember.call(
          group: group,
          user: owner,
          membership_id: 999999
        )
        expect(context).to be_a_failure
        expect(context.error).to eq("Membership not found in this group.")
        expect(context.code).to eq("membership_not_found")
      end
    end

    context "when destroy fails" do
      it "fails and returns error" do
        allow_any_instance_of(Groups::Membership).to receive(:destroy).and_return(false)

        context = Groups::RemoveMember.call(
          group: group,
          user: owner,
          membership_id: member_membership.id
        )
        expect(context).to be_a_failure
        expect(context.error).to eq("Failed to remove member.")
        expect(context.code).to eq("remove_failed")
      end
    end
  end
end
