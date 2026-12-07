require "rails_helper"

describe "pages/routes/new.html.erb" do
  let(:form) { create :form, pages: [page, create(:page, position: 2), create(:page, position: 3)], name: "Test Form" }
  let(:page) { create :page, :with_selection_settings, position: 1 }
  let(:route_input) { Routes::BuildService.new(form:).build_new_route(page) }
  let(:saved_routes) { [] }

  before do
    render template: "pages/routes/new", locals: { current_form: form, page:, route_input:, saved_routes: }
  end

  it "has the correct title" do
    expect(view.content_for(:title)).to have_text(t("page_titles.new_route"))
  end

  it "has the correct back link" do
    expect(view.content_for(:back_link)).to have_link(
      t("back_link.routes"),
      href: routes_path(form_id: form.id),
    )
  end

  it "has the question number in a caption" do
    expect(rendered).to have_css("span.govuk-caption-l", text: "Question 1’s routes")
  end

  it "has the correct page heading" do
    expect(rendered).to have_css("h1.govuk-heading-l", text: t("page_titles.new_route"))
  end

  it "has a dropdown for the answer values" do
    expect(rendered).to have_select(I18n.t("helpers.label.forms_route_input.answer_value"))
  end

  it "has a dropdown containing the available goto pages" do
    expect(rendered).to have_select(I18n.t("helpers.label.forms_route_input.goto"))
  end

  it "has a submit button" do
    expect(rendered).to have_button(text: "Save and continue", type: "submit", class: "govuk-button")
  end

  context "when the route_input has validation errors" do
    let(:route_input) do
      input = Routes::BuildService.new(form:).build_new_route(page)
      input.errors.add(:answer_value, :blank)
      input
    end

    it "displays the error summary" do
      expect(rendered).to have_css(".govuk-error-summary")
    end

    it "displays an inline error message" do
      expect(rendered).to have_text(I18n.t("activemodel.errors.models.forms/route_input.attributes.answer_value.blank"))
    end

    it "sets the page title with error prefix" do
      expect(view.content_for(:title)).to eq(title_with_error_prefix(t("page_titles.new_route"), true))
    end
  end
end
