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
  validate :webhook_url_is_https, if: -> { webhook? && webhook_url.present? }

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

  def webhook_url_is_https
    uri = URI.parse(webhook_url)
    errors.add(:webhook_url, :invalid) unless uri.is_a?(URI::HTTPS) && uri.host.present?
  rescue URI::InvalidURIError
    errors.add(:webhook_url, :invalid)
  end
end
