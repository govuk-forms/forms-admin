# Generates the secret used to sign requests to a webhook, in the Standard Webhooks format (https://www.standardwebhooks.com/).
#
# The secret is an HMAC that KMS generates from the webhook's endpoint ID and secret version, using a key that never leaves KMS.
# This means we don't need to store or send secrets: forms-runner generates the same secret when it signs a request.
# To rotate a webhook's secret, increment its version.
#
# forms-runner must build the message in exactly the same way, or the secrets won't match.
class WebhookSigningSecretService
  REGION = "eu-west-2".freeze
  MAC_ALGORITHM = "HMAC_SHA_256".freeze
  SECRET_PREFIX = "whsec_".freeze

  def initialize(endpoint_id:, version:)
    raise ArgumentError, "endpoint_id must be present" if endpoint_id.blank?
    raise ArgumentError, "version must be a positive integer" unless version.is_a?(Integer) && version.positive?

    @endpoint_id = endpoint_id
    @version = version
  end

  # The MAC from KMS is 32 raw bytes, which we base64 encode so they can be shown and copied as text. Standard Webhooks
  # libraries expect this: they remove the whsec_ prefix and decode the rest to get the key. The prefix also makes it
  # clear what the value is, and helps secret scanners spot it if it's leaked.
  def signing_secret
    "#{SECRET_PREFIX}#{Base64.strict_encode64(mac)}"
  end

private

  def mac
    kms_client.generate_mac(
      key_id: Settings.aws.webhook_signing_kms_key_id,
      mac_algorithm: MAC_ALGORITHM,
      message:,
    ).mac
  end

  def message
    "v#{@version}:#{@endpoint_id}"
  end

  def kms_client
    Aws::KMS::Client.new(region: REGION)
  end
end
