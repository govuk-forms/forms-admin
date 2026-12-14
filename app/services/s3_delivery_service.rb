class S3DeliveryService
  def initialize(form:)
    @form = form
  end

  def enable(s3_bucket_name:, s3_bucket_aws_account_id:, s3_bucket_region:, format:, disable_email: false)
    delivery_configuration = @form.delivery_configurations.find_or_initialize_by(delivery_method: :s3, delivery_schedule: :immediate)
    delivery_configuration.formats = [format]
    delivery_configuration.save!

    if disable_email
      @form.delivery_configurations.where(delivery_method: :email, delivery_schedule: :immediate).destroy_all
    end

    @form.update!(s3_bucket_name:, s3_bucket_aws_account_id:, s3_bucket_region:)

    if @form.is_live?
      @form.form_documents.where(tag: "live").find_each do |form_document|
        content = form_document.content

        content["s3_bucket_name"] = s3_bucket_name
        content["s3_bucket_aws_account_id"] = s3_bucket_aws_account_id
        content["s3_bucket_region"] = s3_bucket_region

        delivery_configurations = content["delivery_configurations"]
        existing_s3_configuration = delivery_configurations.find { |d| d["delivery_method"] == "s3" && d["delivery_schedule"] == "immediate" }

        if existing_s3_configuration.present?
          existing_s3_configuration["formats"] = [format]
        else
          delivery_configurations << DeliveryConfiguration.new(form: @form, delivery_method: "s3", delivery_schedule: "immediate", formats: [format])
        end

        if disable_email
          delivery_configurations.reject! { |d| d["delivery_method"] == "email" && d["delivery_schedule"] == "immediate" }
        end

        form_document.save!
      end
    end
  end
end
