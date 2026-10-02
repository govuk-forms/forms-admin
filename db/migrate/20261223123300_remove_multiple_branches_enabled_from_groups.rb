class RemoveMultipleBranchesEnabledFromGroups < ActiveRecord::Migration[8.1]
  def change
    remove_column :groups, :multiple_branches_enabled, :boolean
  end
end
