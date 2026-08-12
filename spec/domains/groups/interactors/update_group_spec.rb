require "rails_helper"

RSpec.describe Groups::UpdateGroup, type: :interactor do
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
      it "updates the group settings and name successfully" do
        context = Groups::UpdateGroup.call(
          group: group,
          user: owner,
          name: "Updated Group Name",
          settings: { dark_mode: true }
        )

        expect(context).to be_a_success
        expect(group.reload.name).to eq("Updated Group Name")
        expect(group.settings).to eq({ "dark_mode" => true })
      end

      it "updates settings without updating name" do
        context = Groups::UpdateGroup.call(
          group: group,
          user: owner,
          settings: { dark_mode: false }
        )
        expect(context).to be_a_success
        expect(group.reload.settings).to eq({ "dark_mode" => false })
      end

      it "updates name without updating settings" do
        context = Groups::UpdateGroup.call(
          group: group,
          user: owner,
          name: "Only Name Updated"
        )
        expect(context).to be_a_success
        expect(group.reload.name).to eq("Only Name Updated")
      end

      it "fails if validation fails" do
        context = Groups::UpdateGroup.call(
          group: group,
          user: owner,
          name: ""
        )

        expect(context).to be_a_failure
        expect(context.error).to eq("Name can't be blank")
      end
    end

    context "when user is a member but not the owner" do
      it "fails with unauthorized" do
        context = Groups::UpdateGroup.call(
          group: group,
          user: member,
          name: "Cheating"
        )

        expect(context).to be_a_failure
        expect(context.error).to eq("You are not authorized to update this group.")
        expect(context.code).to eq("unauthorized")
      end
    end

    context "when user is not a member" do
      it "fails with unauthorized" do
        context = Groups::UpdateGroup.call(
          group: group,
          user: non_member,
          name: "Stranger Danger"
        )

        expect(context).to be_a_failure
        expect(context.error).to eq("You are not authorized to update this group.")
        expect(context.code).to eq("unauthorized")
      end
    end
  end
end
