class AddWebhookUrlToDeliveryConfigurations < ActiveRecord::Migration[8.1]
  def change
    add_column :delivery_configurations, :webhook_url, :string
  end
end
