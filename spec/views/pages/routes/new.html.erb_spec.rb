require "rails_helper"

describe "pages/routes/new.html.erb" do
  let(:form) { create :form, pages: [page, create(:page, position: 2), create(:page, position: 3)], name: "Test Form" }
  let(:page) { create :page, :with_selection_settings, position: 1 }
  let(:route_input) { Routes::BuildService.new(form:).build_new_route(page) }
  let(:existing_routes) { [] }

  before do
    render template: "pages/routes/new", locals: { current_form: form, page:, route_input:, existing_routes: }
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

  context "when the page has options without routes" do
    let(:page) { create :page, :with_selection_settings, position: 1, selection_options_count: 11 }

    it "shows the default route text" do
      expect(rendered).to have_text("All other options go to 2.")
    end
  end

  context "when all options have routes" do
    let(:page) { create :page, :with_selection_settings, position: 1, selection_options_count: 11 }

    before do
      (1..11).each do |i|
        create :condition, routing_page_id: page.id, check_page_id: page.id,
                           goto_page_id: form.pages.second.id, answer_value: "Option #{i}"
      end
      page.reload
      render template: "pages/routes/new", locals: { current_form: form, page:, route_input:, existing_routes: [] }
    end

    it "does not show the default route text" do
      expect(rendered).to have_no_text("For all other options, go to:")
    end
  end

  context "when saved routes are present" do
    before do
      second_page = form.pages.second
      build_service = Routes::BuildService.new(form:)
      condition = create(:condition, routing_page_id: page.id, check_page_id: page.id, goto_page_id: second_page.id, answer_value: "Option 1")
      conditions_by_key = { [page.id, "Option 1"] => condition }
      existing_routes_data = build_service.build_routes_for_existing_conditions_for_selection_page(page, conditions_by_key)
      render template: "pages/routes/new", locals: { current_form: form, page:, route_input:, existing_routes: existing_routes_data }
    end

    it "displays saved routes as select dropdowns" do
      expect(rendered).to have_select("existing_routes[0][goto]")
    end

    it "displays hidden fields for page_id and answer_value" do
      expect(rendered).to have_field("existing_routes[0][page_id]", type: :hidden)
      expect(rendered).to have_field("existing_routes[0][answer_value]", type: :hidden, with: "Option 1")
    end

    it "displays the route label text" do
      expect(rendered).to have_text("If option 1 (Option 1), go to:")
    end

    it "pre-selects the current goto value in the dropdown" do
      expect(rendered).to have_select("existing_routes[0][goto]")
      doc = Nokogiri::HTML(rendered)
      select_elem = doc.at_css("select[name='existing_routes[0][goto]']")
      # First option should be the default value (since route.goto is DefaultValue)
      first_option = select_elem.at_css("option:first-child")
      expect(first_option[:value]).to eq("page_#{form.pages.second.id}")
    end
  end
end
