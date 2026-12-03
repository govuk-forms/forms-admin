require "rails_helper"

describe UserUpdateService do
  subject(:user_update_service) do
    described_class.new(user, params)
  end

  describe "#update_user" do
    let(:user) { build :user }
    let(:params) { {} }

    it "returns the value of user.update" do
      allow(user).to receive(:update).and_return(true)
      expect(user_update_service.update_user).to be true
    end

    it "calls remove_membership if user is updated" do
      allow(user).to receive(:update).and_return(true)
      allow(Membership).to receive(:destroy_invalid_organisation_memberships)
      user_update_service.update_user
      expect(Membership).to have_received(:destroy_invalid_organisation_memberships).with(user)
    end

    context "when user is not updated" do
      before do
        allow(user).to receive(:update).and_return(false)
      end

      it "does not call remove_membership if user is not updated" do
        allow(Membership).to receive(:destroy_invalid_organisation_memberships)
        user_update_service.update_user
        expect(Membership).not_to have_received(:destroy_invalid_organisation_memberships).with(user)
      end
    end
  end
end
