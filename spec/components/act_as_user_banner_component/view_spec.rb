require "rails_helper"

RSpec.describe ActAsUserBannerComponent::View, type: :component do
  renders_the_user_role = "renders the user role"
  let(:original_user) { create :super_admin_user }
  let(:acting_as_user) { create :user, name: "Stacey Fakename" }

  before do
    render_inline(described_class.new(acting_as_user, original_user))
  end

  context "when given nil as original user" do
    let(:original_user) { nil }

    it "does not render the component" do
      expect(page).not_to have_selector("*")
    end
  end

  it "renders the user name" do
    expect(page).to have_text "Stacey Fakename"
  end

  it "renders the user's organisation" do
    expect(page).to have_text "from #{acting_as_user.organisation.name}"
  end

  context "when the user is an organisation admin" do
    let(:acting_as_user) { create :organisation_admin_user }

    it renders_the_user_role do
      expect(page).to have_text(/You are acting as .* an organisation admin/)
    end
  end

  context "when the user is an standard user" do
    let(:acting_as_user) { create :user, role: :standard }

    it renders_the_user_role do
      expect(page).to have_text(/You are acting as .* a standard user/)
    end
  end
end
