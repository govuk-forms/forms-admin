class AddWebhookSigningSecretColumnsToDeliveryConfigurations < ActiveRecord::Migration[8.1]
  def change
    change_table :delivery_configurations, bulk: true do |t|
      t.string :webhook_endpoint_id
      t.integer :webhook_signing_secret_version
    end
    add_index :delivery_configurations, :webhook_endpoint_id, unique: true
  end
end
