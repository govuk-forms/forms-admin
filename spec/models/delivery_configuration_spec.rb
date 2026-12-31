require "rails_helper"

RSpec.describe DeliveryConfiguration, type: :model do
  describe "factory" do
    it "has a valid factory" do
      expect(build(:delivery_configuration)).to be_valid
    end

    it "is invalid without a form" do
      delivery_configuration = build(:delivery_configuration, form: nil)

      expect(delivery_configuration).not_to be_valid
    end
  end

  describe "traits" do
    it "builds a batch email configuration" do
      delivery_configuration = build(:delivery_configuration, :batch_email)

      expect(delivery_configuration.delivery_method).to eq("email")
      expect(delivery_configuration.formats).to eq(%w[csv])
      expect(delivery_configuration.delivery_schedule).to eq("immediate")
    end

    it "builds a daily email configuration" do
      delivery_configuration = build(:delivery_configuration, :daily_email)

      expect(delivery_configuration.delivery_method).to eq("email")
      expect(delivery_configuration.formats).to eq(%w[csv])
      expect(delivery_configuration.delivery_schedule).to eq("daily")
    end

    it "builds a weekly email configuration" do
      delivery_configuration = build(:delivery_configuration, :weekly_email)

      expect(delivery_configuration.delivery_method).to eq("email")
      expect(delivery_configuration.formats).to eq(%w[csv])
      expect(delivery_configuration.delivery_schedule).to eq("weekly")
    end

    it "builds an s3 configuration" do
      delivery_configuration = build(:delivery_configuration, :s3)

      expect(delivery_configuration.delivery_method).to eq("s3")
      expect(delivery_configuration.delivery_schedule).to eq("immediate")
      expect(delivery_configuration.formats).to eq(%w[csv])
    end

    it "builds a webhook configuration" do
      delivery_configuration = build(:delivery_configuration, :webhook)

      expect(delivery_configuration.delivery_method).to eq("webhook")
      expect(delivery_configuration.delivery_schedule).to eq("immediate")
      expect(delivery_configuration.formats).to eq(%w[json])
      expect(delivery_configuration.webhook_url).to eq("https://example.com/webhook")
    end
  end

  describe "validations" do
    it "is valid with valid formats" do
      delivery_configuration = build(:delivery_configuration, formats: %w[csv json])

      expect(delivery_configuration).to be_valid
    end

    it "is valid with an empty formats array" do
      delivery_configuration = build(:delivery_configuration, formats: [])

      expect(delivery_configuration).to be_valid
    end

    it "is invalid with an invalid format" do
      delivery_configuration = build(:delivery_configuration, formats: %w[csv xml])

      expect(delivery_configuration).not_to be_valid
    end

    context "when the delivery method is webhook" do
      it "is invalid without a webhook url" do
        delivery_configuration = build(:delivery_configuration, :webhook, webhook_url: nil)

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_url]).to include("can't be blank")
      end

      it "is invalid with a non-https webhook url" do
        delivery_configuration = build(:delivery_configuration, :webhook, webhook_url: "http://example.com/webhook")

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_url]).to include("Webhook URL must start with https://")
      end

      it "is invalid with a webhook url without a scheme" do
        delivery_configuration = build(:delivery_configuration, :webhook, webhook_url: "example.com/webhook")

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_url]).to include("Webhook URL must start with https://")
      end

      it "is invalid with a webhook url without a host" do
        delivery_configuration = build(:delivery_configuration, :webhook, webhook_url: "https:///webhook")

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_url]).to include("Webhook URL must include a domain name, like https://example.com/webhook")
      end

      it "is invalid with a malformed webhook url" do
        delivery_configuration = build(:delivery_configuration, :webhook, webhook_url: "https://exa mple.com")

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_url]).to include("Webhook URL is not a valid URL, check it for spaces or other characters that are not allowed")
      end

      it "is invalid with a signing secret version of zero" do
        delivery_configuration = build(:delivery_configuration, :webhook, webhook_signing_secret_version: 0)

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_signing_secret_version]).to include("must be greater than 0")
      end
    end

    context "when the delivery method is not webhook" do
      it "is invalid with a webhook url" do
        delivery_configuration = build(:delivery_configuration, :s3, webhook_url: "https://example.com/webhook")

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_url]).to include("must be blank")
      end

      it "is invalid with a webhook endpoint ID" do
        delivery_configuration = build(:delivery_configuration, :s3, webhook_endpoint_id: SecureRandom.uuid)

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_endpoint_id]).to include("must be blank")
      end

      it "is invalid with a webhook signing secret version" do
        delivery_configuration = build(:delivery_configuration, :s3, webhook_signing_secret_version: 1)

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_signing_secret_version]).to include("must be blank")
      end
    end
  end

  describe "#as_json" do
    it "does not include the webhook url when the delivery method is not webhook" do
      delivery_configuration = build(:delivery_configuration, :s3)

      expect(delivery_configuration.as_json).to eq(
        "delivery_method" => "s3",
        "delivery_schedule" => "immediate",
        "formats" => %w[csv],
      )
    end

    it "includes the webhook url, endpoint ID and signing secret version when the delivery method is webhook" do
      delivery_configuration = create(:delivery_configuration, :webhook, webhook_signing_secret_version: 2)

      expect(delivery_configuration.as_json).to eq(
        "delivery_method" => "webhook",
        "delivery_schedule" => "immediate",
        "formats" => %w[json],
        "webhook_url" => "https://example.com/webhook",
        "webhook_endpoint_id" => delivery_configuration.webhook_endpoint_id,
        "webhook_signing_secret_version" => 2,
      )
    end
  end

  describe "webhook signing secret fields" do
    context "when the delivery method is webhook" do
      let(:delivery_configuration) { create(:delivery_configuration, :webhook) }

      it "generates a webhook endpoint ID" do
        expect(delivery_configuration.webhook_endpoint_id).to match(/\Awebhook_\h{32}\z/)
      end

      it "sets the signing secret version to 1" do
        expect(delivery_configuration.webhook_signing_secret_version).to eq(1)
      end

      it "does not change them when the delivery configuration is updated" do
        webhook_endpoint_id = delivery_configuration.webhook_endpoint_id

        delivery_configuration.update!(webhook_url: "https://example.com/other-webhook")

        expect(delivery_configuration.reload.webhook_endpoint_id).to eq(webhook_endpoint_id)
        expect(delivery_configuration.webhook_signing_secret_version).to eq(1)
      end
    end

    context "when the delivery method is webhook and the fields are given" do
      let(:webhook_endpoint_id) { SecureRandom.uuid }
      let(:delivery_configuration) { create(:delivery_configuration, :webhook, webhook_endpoint_id:, webhook_signing_secret_version: 3) }

      it "keeps them" do
        expect(delivery_configuration.webhook_endpoint_id).to eq(webhook_endpoint_id)
        expect(delivery_configuration.webhook_signing_secret_version).to eq(3)
      end
    end

    context "when the delivery method is not webhook" do
      let(:delivery_configuration) { create(:delivery_configuration, :s3) }

      it "does not set them" do
        expect(delivery_configuration.webhook_endpoint_id).to be_nil
        expect(delivery_configuration.webhook_signing_secret_version).to be_nil
      end
    end
  end
end
