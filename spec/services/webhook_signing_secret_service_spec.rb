require "rails_helper"

RSpec.describe WebhookSigningSecretService do
  subject(:service) { described_class.new(endpoint_id:, version:) }

  let(:endpoint_id) { "webhook_7b7a3f5e2c1d4e8f9a6b0c3d2e1f4a5b" }
  let(:version) { 1 }
  let(:kms_key_id) { "arn:aws:kms:eu-west-2:123456789012:key/webhook-signing-key" }
  let(:mac) { "a" * 32 }
  let(:kms_client) { Aws::KMS::Client.new(stub_responses: true) }

  before do
    allow(Settings.aws).to receive(:webhook_signing_kms_key_id).and_return(kms_key_id)
    allow(Aws::KMS::Client).to receive(:new).and_return(kms_client)
    kms_client.stub_responses(:generate_mac, { mac:, key_id: kms_key_id, mac_algorithm: "HMAC_SHA_256" })
  end

  describe "#initialize" do
    context "when the endpoint ID is blank" do
      let(:endpoint_id) { "" }

      it "raises an ArgumentError" do
        expect { service }.to raise_error(ArgumentError, "endpoint_id must be present")
      end
    end

    context "when the version is zero" do
      let(:version) { 0 }

      it "raises an ArgumentError" do
        expect { service }.to raise_error(ArgumentError, "version must be a positive integer")
      end
    end

    context "when the version is not an integer" do
      let(:version) { "1" }

      it "raises an ArgumentError" do
        expect { service }.to raise_error(ArgumentError, "version must be a positive integer")
      end
    end
  end

  describe "#signing_secret" do
    it "returns the MAC from KMS as a Standard Webhooks secret" do
      expect(service.signing_secret).to eq("whsec_#{Base64.strict_encode64(mac)}")
    end

    it "asks KMS for an HMAC of the endpoint ID and version using the webhook signing key" do
      service.signing_secret

      expect(kms_client.api_requests.first[:params]).to eq({
        key_id: kms_key_id,
        mac_algorithm: "HMAC_SHA_256",
        message: "v1:#{endpoint_id}",
      })
    end

    it "uses the eu-west-2 region" do
      service.signing_secret

      expect(Aws::KMS::Client).to have_received(:new).with(region: "eu-west-2")
    end

    context "when the version has been incremented" do
      let(:version) { 2 }

      it "asks KMS for an HMAC of the new version" do
        service.signing_secret

        expect(kms_client.api_requests.first[:params][:message]).to eq("v2:#{endpoint_id}")
      end
    end

    # forms-runner generates signing secrets in the same way, and its spec has this same example. If you change this
    # example, every webhook's signing secret will change, and forms-runner will sign requests with different secrets
    # to the ones we show users.
    context "with the example shared with forms-runner" do
      let(:endpoint_id) { "webhook_7b7a3f5e2c1d4e8f9a6b0c3d2e1f4a5b" }
      let(:version) { 1 }
      let(:mac) { (0..31).to_a.pack("C*") }

      it "asks KMS for an HMAC of the expected message" do
        service.signing_secret

        expect(kms_client.api_requests.first[:params][:message]).to eq("v1:webhook_7b7a3f5e2c1d4e8f9a6b0c3d2e1f4a5b")
      end

      it "returns the expected signing secret" do
        expect(service.signing_secret).to eq("whsec_AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=")
      end
    end

    context "when KMS returns an error" do
      before do
        kms_client.stub_responses(:generate_mac, "AccessDeniedException")
      end

      it "raises the error" do
        expect { service.signing_secret }.to raise_error(Aws::KMS::Errors::AccessDeniedException)
      end
    end
  end
end
