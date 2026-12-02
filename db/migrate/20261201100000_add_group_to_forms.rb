class AddGroupToForms < ActiveRecord::Migration[8.1]
  def change
    add_reference :forms, :group, foreign_key: true
  end
end
