require "rails_helper"

RSpec.describe Forms::CopyController, type: :request do
  let(:id) { form.id }
  let(:form) { create(:form) }

  let(:group) { create(:group, organisation: standard_user.organisation, status: :active) }

  before do
    Membership.create!(group_id: group.id, user: standard_user, added_by: standard_user)
    form.update!(group:)
    login_as_standard_user
  end

  describe "#copy" do
    before do
      get copy_form_path(id, "draft")
    end

    it "returns 200" do
      expect(response).to have_http_status(:ok)
    end

    it "renders copy template" do
      expect(response).to render_template(:confirm)
    end

    describe "#set_back_link" do
      context "when copying a draft form" do
        it "sets the back link to the draft form edit page" do
          get copy_form_path(id, "draft")
          expect(assigns(:back_link)).to eq({ url: form_path(form.id), body: I18n.t("back_link.form_edit") })
        end
      end

      context "when copying a live form" do
        let(:form) { create(:form, :live) }

        it "sets the back link to the live form view page" do
          get copy_form_path(id, "live")
          expect(assigns(:back_link)).to eq({ url: live_form_path(form.id), body: I18n.t("back_link.form_view") })
        end
      end

      context "when copying an archived form" do
        let(:form) { create(:form, :archived) }

        it "sets the back link to the archived form view page" do
          get copy_form_path(id, "archived")
          expect(assigns(:back_link)).to eq({ url: archived_form_path(form.id), body: I18n.t("back_link.form_view") })
        end
      end
    end
  end

  describe "#create" do
    before do
      create(:organisation_admin_user, organisation: standard_user.organisation)
    end

    context "when the copy is successful" do
      it "redirects to the form page" do
        post create_copy_form_path(id), params: { forms_copy_input: { name: "Copied Form", tag: "draft" } }

        expect(response).to have_http_status(:found)
        expect(response).to redirect_to(form_path(Form.last.id))
      end

      it "sends an email to the organisation admins" do
        post create_copy_form_path(id), params: { forms_copy_input: { name: "Copied Form", tag: "draft" } }
        expect(ActionMailer::Base.deliveries.count).to eq(1)

        template_id = Settings.govuk_notify.admin_alerts.copied_draft_form_created_template_id
        expect(ActionMailer::Base.deliveries.last.govuk_notify_template).to eq(template_id)
      end
    end

    context "when the copy fails" do
      it "renders the confirm template" do
        post create_copy_form_path(id), params: { forms_copy_input: { name: "", tag: "draft" } }

        expect(response).to have_http_status(:ok)
        expect(response).to render_template(:confirm)
      end

      it "does not send an email to the organisation admins" do
        post create_copy_form_path(id), params: { forms_copy_input: { name: "", tag: "draft" } }
        expect(ActionMailer::Base.deliveries.count).to eq(0)
      end
    end
  end
end
