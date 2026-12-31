require "rails_helper"

RSpec.describe Forms::WebhookSigningSecretController, type: :request do
  let(:form) { create(:form) }
  let(:group) { create(:group, organisation: test_org) }
  let(:user) { create(:user, :can_view_webhook_signing_secrets, organisation: test_org) }
  let(:signing_secret) { "whsec_c2lnbmluZy1zZWNyZXQ=" }
  let(:signing_secret_service) { instance_double(WebhookSigningSecretService, signing_secret:) }
  let!(:delivery_configuration) { create(:delivery_configuration, :webhook, form:, webhook_url: "https://example.com/webhook") }

  before do
    form.update!(group:)

    allow(WebhookSigningSecretService).to receive(:new).and_return(signing_secret_service)
    allow(Rails.logger).to receive(:info).and_call_original

    Membership.create!(group:, user:, added_by: user)
  end

  describe "#show" do
    context "when the user has permission to view webhook signing secrets" do
      before do
        login_as user
        get webhook_signing_secret_path(form_id: form.id)
      end

      it "returns 200" do
        expect(response).to have_http_status(:ok)
      end

      it "shows the webhook URL" do
        expect(response.body).to include("https://example.com/webhook")
      end

      it "generates the signing secret from the webhook's endpoint ID and signing secret version" do
        expect(WebhookSigningSecretService).to have_received(:new).with(
          endpoint_id: delivery_configuration.webhook_endpoint_id,
          version: delivery_configuration.webhook_signing_secret_version,
        )
      end

      it "shows the signing secret" do
        expect(response.body).to include(signing_secret)
      end

      it "tells caches not to store the response" do
        expect(response.headers["Cache-Control"]).to eq("no-store")
      end

      it "logs that the signing secret was viewed" do
        expect(Rails.logger).to have_received(:info).with("Viewed webhook signing secret")
      end
    end

    context "when the user is a super admin" do
      before do
        login_as_super_admin_user
        get webhook_signing_secret_path(form_id: form.id)
      end

      it "shows the signing secret" do
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(signing_secret)
      end
    end

    context "when the user does not have permission to view webhook signing secrets" do
      let(:user) { create(:user, organisation: test_org) }

      before do
        login_as user
        get webhook_signing_secret_path(form_id: form.id)
      end

      it "returns 403" do
        expect(response).to have_http_status(:forbidden)
      end

      it "does not show the signing secret" do
        expect(response.body).not_to include(signing_secret)
      end

      it "does not generate the signing secret" do
        expect(WebhookSigningSecretService).not_to have_received(:new)
      end
    end

    context "when the form does not have webhook delivery enabled" do
      before do
        delivery_configuration.destroy!
        login_as user
        get webhook_signing_secret_path(form_id: form.id)
      end

      it "returns 404" do
        expect(response).to have_http_status(:not_found)
      end

      it "does not generate the signing secret" do
        expect(WebhookSigningSecretService).not_to have_received(:new)
      end
    end
  end
end
