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
    end

    context "when the delivery method is not webhook" do
      it "is invalid with a webhook url" do
        delivery_configuration = build(:delivery_configuration, :s3, webhook_url: "https://example.com/webhook")

        expect(delivery_configuration).not_to be_valid
        expect(delivery_configuration.errors[:webhook_url]).to include("must be blank")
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

    it "includes the webhook url when the delivery method is webhook" do
      delivery_configuration = build(:delivery_configuration, :webhook)

      expect(delivery_configuration.as_json).to eq(
        "delivery_method" => "webhook",
        "delivery_schedule" => "immediate",
        "formats" => %w[json],
        "webhook_url" => "https://example.com/webhook",
      )
    end
  end
end
