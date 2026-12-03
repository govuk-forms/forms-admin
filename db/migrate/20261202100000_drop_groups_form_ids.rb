class DropGroupsFormIds < ActiveRecord::Migration[8.1]
  def change
    drop_table :groups_form_ids, id: false do |t|
      t.bigint :form_id, null: false
      t.bigint :group_id, null: false
      t.index :form_id, unique: true
      t.index :group_id
    end
  end
end
