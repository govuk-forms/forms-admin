class AddCanViewWebhookSigningSecretsToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :can_view_webhook_signing_secrets, :boolean, default: false, null: false
  end
end
