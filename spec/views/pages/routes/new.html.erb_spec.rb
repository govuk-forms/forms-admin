require "rails_helper"

describe "pages/routes/new.html.erb" do
  let(:form) { create :form, pages: [page, create(:page, position: 2), create(:page, position: 3)], name: "Test Form" }
  let(:page) { create :page, :with_selection_settings, position: 1 }
  let(:route_input) { Routes::BuildService.new(form:).build_new_route(page) }

  before do
    render template: "pages/routes/new", locals: { current_form: form, page:, route_input: }
  end

  it "has the correct title" do
    expect(view.content_for(:title)).to have_content(t("page_titles.new_route"))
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
    expect(rendered).to have_css("button[type='submit']", text: "Save and continue")
  end
end
