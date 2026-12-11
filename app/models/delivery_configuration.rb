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

  def as_json(options = {})
    options[:only] ||= default_json_fields
    super(options)
  end

private

  def default_json_fields
    fields = %i[delivery_method formats delivery_schedule]
    fields << :webhook_url if webhook?
    fields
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
