class GroupForm < ApplicationRecord
  self.primary_key = %i[form_id group_id]
  self.table_name = :groups_form_ids

  belongs_to :group
  belongs_to :form

  # Keep forms.group_id in step while code still writes to groups_form_ids
  after_save { Form.where(id: form_id).update_all(group_id:) }
end
