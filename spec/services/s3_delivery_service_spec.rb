require "rails_helper"

describe S3DeliveryService do
  subject(:s3_delivery_service) { described_class.new(form:) }

  let(:form) { create(:form) }

  describe "#enable" do
    let(:enable_args) do
      {
        s3_bucket_name: "test-bucket",
        s3_bucket_aws_account_id: "123456789012",
        s3_bucket_region: "eu-west-1",
        format: "csv",
      }
    end

    it "sets the S3 bucket details on the form" do
      s3_delivery_service.enable(**enable_args)

      expect(form.reload).to have_attributes(s3_bucket_name: "test-bucket", s3_bucket_aws_account_id: "123456789012", s3_bucket_region: "eu-west-1")
    end

    it "adds an immediate S3 delivery configuration with the given format" do
      s3_delivery_service.enable(**enable_args)

      expect(form.reload.s3_delivery_configuration.formats).to eq(%w[csv])
    end

    context "when disabling email delivery" do
      let(:form) { create(:form, :with_email_delivery) }

      it "removes the immediate email delivery configuration" do
        s3_delivery_service.enable(**enable_args, disable_email: true)

        expect(form.reload.immediate_email_delivery_configuration).to be_nil
      end
    end

    context "when the form is live" do
      let(:form) { create(:form, :live) }

      it "updates the live form document" do
        s3_delivery_service.enable(**enable_args)

        content = form.reload.latest_form_document.content
        expect(content).to include("s3_bucket_name" => "test-bucket", "s3_bucket_aws_account_id" => "123456789012", "s3_bucket_region" => "eu-west-1")
        expect(content["delivery_configurations"]).to include(a_hash_including("delivery_method" => "s3", "formats" => %w[csv]))
      end
    end

    context "when the form is live and disabling email delivery" do
      let(:form) { create(:form, :with_email_delivery, :live) }

      it "removes email delivery from the live form document" do
        s3_delivery_service.enable(**enable_args, disable_email: true)

        expect(form.reload.latest_form_document.content["delivery_configurations"])
          .not_to include(a_hash_including("delivery_method" => "email"))
      end
    end
  end
end
