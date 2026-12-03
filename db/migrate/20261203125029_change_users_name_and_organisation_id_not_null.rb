class ChangeUsersNameAndOrganisationIdNotNull < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.change_null :name, false
      t.change_null :organisation_id, false
    end
  end
end
