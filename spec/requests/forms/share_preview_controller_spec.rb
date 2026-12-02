require "rails_helper"

RSpec.describe Forms::SharePreviewController, type: :request do
  let(:form) { create(:form, share_preview_completed: false) }
  let(:id) { form.id }

  let(:current_user) { standard_user }
  let(:group) { create(:group, organisation: standard_user.organisation) }

  before do
    Membership.create!(group_id: group.id, user: standard_user, added_by: standard_user)
    form.update!(group:)

    login_as current_user
  end

  describe "#new" do
    before do
      get share_preview_path(id)
    end

    it "returns 200" do
      expect(response).to have_http_status(:ok)
    end

    it "renders the template" do
      expect(response).to render_template(:new)
    end

    context "when the user is not authorized" do
      let(:current_user) { build :user }

      it "returns 403" do
        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe "#create" do
    let(:mark_complete) { "true" }
    let(:params) { { forms_share_preview_input: { form:, mark_complete: } } }

    context "when 'Yes' is selected" do
      it "updates the form" do
        expect {
          post(share_preview_create_path(id), params:)
        }.to change { form.reload.share_preview_completed }.to(true)
      end

      it "redirects to the form" do
        post(share_preview_create_path(id), params:)
        expect(response).to redirect_to(form_path(id))
      end

      it "displays a success banner" do
        post(share_preview_create_path(id), params:)
        expect(flash[:success]).to eq(I18n.t("banner.success.form.share_preview_completed"))
      end
    end

    context "when 'No' is selected" do
      let(:mark_complete) { "false" }
      let(:form) { create(:form, share_preview_completed: true) }

      it "updates the form" do
        expect {
          post(share_preview_create_path(id), params:)
        }.to change { form.reload.share_preview_completed }.to(false)
      end

      it "redirects to the form" do
        post(share_preview_create_path(id), params:)
        expect(response).to redirect_to(form_path(id))
      end

      it "does not display a success banner" do
        post(share_preview_create_path(id), params:)
        expect(flash).to be_empty
      end
    end

    context "when no value is selected" do
      let(:mark_complete) { "" }

      it "does not update the form" do
        expect {
          post(share_preview_create_path(id), params:)
        }.not_to(change { form.reload.share_preview_completed })
      end

      it "returns an 422" do
        post(share_preview_create_path(id), params:)
        expect(response).to have_http_status(:unprocessable_content)
      end

      it "re-renders the page with an error" do
        post(share_preview_create_path(id), params:)
        expect(response).to render_template(:new)
        expect(response.body).to include("You must choose an option")
      end
    end

    context "when the user is not authorized" do
      let(:current_user) { build :user }

      it "returns 403" do
        post(share_preview_create_path(id), params:)
        expect(response).to have_http_status(:forbidden)
      end
    end
  end
end
