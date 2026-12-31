module Forms
  class WebhookSigningSecretController < FormsController
    before_action :check_user_has_permission

    def show
      delivery_configuration = current_form.webhook_delivery_configuration
      raise NotFoundError if delivery_configuration.nil?

      response.headers["Cache-Control"] = "no-store"

      @webhook_url = delivery_configuration.webhook_url
      @signing_secret = WebhookSigningSecretService.new(
        endpoint_id: delivery_configuration.webhook_endpoint_id,
        version: delivery_configuration.webhook_signing_secret_version,
      ).signing_secret

      Rails.logger.info("Viewed webhook signing secret")
    end

  private

    def check_user_has_permission
      authorize current_form, :can_view_webhook_signing_secret?
    end
  end
end
