require "rails_helper"

RSpec.describe Groups::AddMember, type: :interactor do
  describe ".call" do
    let(:owner) { create(:user) }
    let(:member) { create(:user) }
    let(:non_member) { create(:user) }
    let!(:invitee) { create(:user, email: "invitee@example.com") }
    let(:group) { create(:group) }

    before do
      create(:membership, group: group, user: owner, role: "owner")
      create(:membership, group: group, user: member, role: "member")
    end

    context "when requesting user is the owner" do
      it "adds the member successfully" do
        expect {
          context = Groups::AddMember.call(
            group: group,
            user: owner,
            email: "invitee@example.com"
          )
          expect(context).to be_a_success
          expect(context.membership.role).to eq("member")
          expect(context.membership.user).to eq(invitee)
        }.to change(Groups::Membership, :count).by(1)
      end

      it "fails if email is blank" do
        context = Groups::AddMember.call(
          group: group,
          user: owner,
          email: ""
        )
        expect(context).to be_a_failure
        expect(context.error).to eq("Email is required.")
        expect(context.code).to eq("missing_email")
      end

      it "fails if user does not exist" do
        context = Groups::AddMember.call(
          group: group,
          user: owner,
          email: "nonexistent@example.com"
        )
        expect(context).to be_a_failure
        expect(context.error).to eq("User not found with this email.")
        expect(context.code).to eq("user_not_found")
      end

      it "fails if user is already in group" do
        context = Groups::AddMember.call(
          group: group,
          user: owner,
          email: member.email
        )
        expect(context).to be_a_failure
        expect(context.error).to eq("User has already been taken")
        expect(context.code).to eq("membership_failed")
      end
    end

    context "when requesting user is a member but not owner" do
      it "fails with unauthorized" do
        expect {
          context = Groups::AddMember.call(
            group: group,
            user: member,
            email: invitee.email
          )
          expect(context).to be_a_failure
          expect(context.error).to eq("You are not authorized to add members to this group.")
          expect(context.code).to eq("unauthorized")
        }.not_to change(Groups::Membership, :count)
      end
    end

    context "when requesting user is a non-member" do
      it "fails with unauthorized" do
        expect {
          context = Groups::AddMember.call(
            group: group,
            user: non_member,
            email: invitee.email
          )
          expect(context).to be_a_failure
          expect(context.error).to eq("You are not authorized to add members to this group.")
          expect(context.code).to eq("unauthorized")
        }.not_to change(Groups::Membership, :count)
      end
    end
  end
end
