require "rails_helper"

describe "forms/archive_form/archive.html.erb" do
  let(:id) { 2 }
  let(:form) { build(:form, :live, id:) }
  let(:confirm_archive_input) { Forms::ConfirmArchiveInput.new(form:) }

  before do
    assign(:confirm_archive_input, confirm_archive_input)
  end

  context "when there are no errors" do
    before do
      render
    end

    it "displays the form" do
      expect(rendered).to have_css("form[action='#{archive_form_update_path(id)}'][method='post']")
      expect(rendered).to have_field("forms_confirm_archive_input[confirm]")
      expect(rendered).to have_button("Save and continue")
    end
  end

  context "when there are errors" do
    before do
      confirm_archive_input.errors.add(:confirm, "is required")
      render
    end

    it "displays the error summary" do
      expect(rendered).to have_css(".govuk-error-summary")
    end

    it "sets the page title with error prefix" do
      expect(view.content_for(:title)).to eq(title_with_error_prefix("Archive this form", true))
    end
  end
end
