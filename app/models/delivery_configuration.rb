class DeliveryConfiguration < ApplicationRecord
  belongs_to :form

  FORMATS = %w[csv json].freeze

  enum :delivery_schedule, {
    immediate: "immediate",
    daily: "daily",
    weekly: "weekly",
  }

  enum :delivery_method, {
    email: "email",
    s3: "s3",
    webhook: "webhook",
  }

  validates :formats, inclusion: { in: FORMATS }
  validates :webhook_url, presence: true, if: :webhook?
  validates :webhook_url, absence: true, unless: :webhook?
  validate :webhook_url_is_valid_https_url, if: -> { webhook? && webhook_url.present? }
  validates :webhook_endpoint_id, :webhook_signing_secret_version, absence: true, unless: :webhook?
  validates :webhook_signing_secret_version, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  before_validation :set_webhook_signing_secret_fields, if: :webhook?

  def as_json(options = {})
    options[:only] ||= default_json_fields
    super(options)
  end

private

  def default_json_fields
    fields = %i[delivery_method formats delivery_schedule]
    # forms-runner generates the webhook's signing secret from its endpoint ID and signing secret version
    fields.push(:webhook_url, :webhook_endpoint_id, :webhook_signing_secret_version) if webhook?
    fields
  end

  def set_webhook_signing_secret_fields
    self.webhook_endpoint_id ||= "webhook_#{SecureRandom.uuid.delete('-')}"
    self.webhook_signing_secret_version ||= 1
  end

  def webhook_url_is_valid_https_url
    uri = URI.parse(webhook_url)

    if !uri.is_a?(URI::HTTPS)
      errors.add(:webhook_url, :not_https)
    elsif uri.host.blank?
      errors.add(:webhook_url, :missing_host)
    end
  rescue URI::InvalidURIError
    errors.add(:webhook_url, :invalid)
  end
end
