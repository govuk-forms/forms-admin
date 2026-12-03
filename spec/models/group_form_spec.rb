require "rails_helper"

RSpec.describe GroupForm, type: :model do
  it "sets the group on the form" do
    form = create :form
    group = create :group

    described_class.create!(form:, group:)

    expect(form.reload.group_id).to eq group.id
  end

  it "updates the group on the form when the form moves group" do
    form = create :form
    group_form = described_class.create!(form:, group: create(:group))
    new_group = create :group

    group_form.update!(group: new_group)

    expect(form.reload.group_id).to eq new_group.id
  end
end
