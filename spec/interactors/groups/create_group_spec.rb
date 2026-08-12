require "rails_helper"

RSpec.describe Groups::CreateGroup, type: :interactor do
  describe ".call" do
    let(:user) { create(:user) }
    let(:valid_params) do
      {
        user: user,
        name: "My New Group",
        currency: "PHP"
      }
    end

    context "with valid parameters" do
      it "succeeds" do
        context = Groups::CreateGroup.call(valid_params)
        expect(context).to be_a_success
      end

      it "creates a group" do
        expect {
          Groups::CreateGroup.call(valid_params)
        }.to change(Groups::Group, :count).by(1)
      end

      it "creates an owner membership" do
        expect {
          Groups::CreateGroup.call(valid_params)
        }.to change(Groups::Membership, :count).by(1)

        group = Groups::Group.last
        membership = group.memberships.first
        expect(membership.user).to eq(user)
        expect(membership.role).to eq("owner")
      end

      it "seeds default categories" do
        expect {
          Groups::CreateGroup.call(valid_params)
        }.to change(Categories::Category, :count).by(4)

        group = Groups::Group.last
        expect(group.categories.pluck(:name)).to match_array(Groups::CreateGroup::DEFAULT_CATEGORIES)
      end
    end

    context "with invalid group parameters" do
      it "fails and returns errors" do
        context = Groups::CreateGroup.call(valid_params.merge(name: ""))
        expect(context).to be_a_failure
        expect(context.error).to eq("Name can't be blank")
        expect(context.details).to be_present
      end
    end

    context "with invalid membership parameters" do
      it "fails and rolls back group creation if membership fails" do
        allow_any_instance_of(Groups::Membership).to receive(:save).and_return(false)
        allow_any_instance_of(Groups::Membership).to receive_message_chain(:errors, :full_messages, :to_sentence).and_return("Membership error")
        allow_any_instance_of(Groups::Membership).to receive_message_chain(:errors, :messages).and_return({ base: [ "Membership error" ] })

        expect {
          context = Groups::CreateGroup.call(valid_params)
          expect(context).to be_a_failure
          expect(context.error).to eq("Membership error")
        }.not_to change(Groups::Group, :count)
      end
    end

    context "with invalid category parameters" do
      it "fails and rolls back group and membership creation if category seeding fails" do
        allow_any_instance_of(Categories::Category).to receive(:save).and_return(false)
        allow_any_instance_of(Categories::Category).to receive_message_chain(:errors, :full_messages, :to_sentence).and_return("Category error")
        allow_any_instance_of(Categories::Category).to receive_message_chain(:errors, :messages).and_return({ base: [ "Category error" ] })

        expect {
          expect {
            context = Groups::CreateGroup.call(valid_params)
            expect(context).to be_a_failure
            expect(context.error).to eq("Category error")
          }.not_to change(Groups::Group, :count)
        }.not_to change(Groups::Membership, :count)
      end

      context "when category validation fails (e.g. blank name)" do
        before do
          stub_const("Groups::CreateGroup::DEFAULT_CATEGORIES", [ "Groceries", "" ])
        end

        it "rolls back group and membership creation" do
          expect {
            expect {
              context = Groups::CreateGroup.call(valid_params)
              expect(context).to be_a_failure
              expect(context.error).to include("Name can't be blank")
            }.not_to change(Groups::Group, :count)
          }.not_to change(Groups::Membership, :count)
        end
      end

      context "when category uniqueness validation fails (duplicate name)" do
        before do
          stub_const("Groups::CreateGroup::DEFAULT_CATEGORIES", [ "Groceries", "Groceries" ])
        end

        it "rolls back group and membership creation" do
          expect {
            expect {
              context = Groups::CreateGroup.call(valid_params)
              expect(context).to be_a_failure
              expect(context.error).to include("Name has already been taken")
            }.not_to change(Groups::Group, :count)
          }.not_to change(Groups::Membership, :count)
        end
      end
    end
  end
end
