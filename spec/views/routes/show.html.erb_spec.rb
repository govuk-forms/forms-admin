require "rails_helper"

describe "routes/show.html.erb" do
  let(:form) { build_stubbed :form, :with_pages, pages: }
  let(:pages) { [] }
  let(:routes_input) { build(:routes_input, form:).assign_form_values }

  def render_page
    assign(:current_form, form)
    assign(:routes_input, routes_input)
    render template: "routes/show", locals: { current_form: form, routes_input: }
  end

  it "has the correct title" do
    render_page
    expect(view.content_for(:title)).to have_text("Edit question routes")
  end

  it "has the correct back link" do
    render_page
    expect(view.content_for(:back_link)).to have_link("Back to your questions", href: form_pages_path(form.id))
  end

  it "has the correct heading and caption" do
    render_page
    expect(rendered).to have_css("h1", text: form.name)
    expect(rendered).to have_css("h1", text: "Edit question routes")
  end

  context "when the form has pages and routes" do
    let(:pages) do
      [
        build_stubbed(
          :page,
          :with_selection_settings,
          id: 101,
          routing_conditions: [
            build_stubbed(
              :condition,
              routing_page_id: 101,
              goto_page_id: 103,
              answer_value: "Option 1",
            ),
          ],
        ),
        build_stubbed(
          :page,
          id: 102,
          routing_conditions: [
            build_stubbed(
              :condition,
              routing_page_id: 102,
              skip_to_end: true,
              answer_value: nil,
            ),
          ],
        ),
        build_stubbed(:page, id: 103),
      ]
    end

    it "shows the using routes details component" do
      render_page
      expect(rendered).to have_text("Using routes")
    end

    it "has a list with a list item for each page" do
      render_page
      expect(rendered).to have_css("ol.app-routes-list > li", count: pages.length)
    end

    it "displays the page's position and question text" do
      render_page
      expect(rendered).to have_css("ol.app-routes-list > li") do |li|
        expect(li).to have_css "h2", text: pages.first.position.to_s
        expect(li).to have_css "h2", text: pages.first.question_text
      end
    end

    it "includes the page's position in the id of the key" do
      render_page
      expect(rendered).to have_css("#page-#{pages.first.position}")
    end

    it "has route inputs for each page except the last one" do
      render_page
      expect(rendered).to have_css('input[name$="[page_id]"][value="101"]', visible: :hidden, count: 2)
      expect(rendered).to have_css('input[name$="[page_id]"][value="102"]', visible: :hidden)
      expect(rendered).to have_no_css('input[name$="[page_id]"][value="103"]', visible: :hidden)
    end

    it "has an empty state message for the last page" do
      render_page
      expect(rendered).to have_css('li[id="page-3"]', text: I18n.t("routes.show.cannot_add_route_to_last_question_in_form"))
    end

    it "has a list of select fields for pages with more than one route input" do
      render_page
      expect(rendered).to have_css('li[id="page-1"]') do |dd|
        expect(dd).to have_css("ul") do |ul|
          expect(ul).to have_css('li .govuk-select[name="forms_routes_input[routes_attributes][0][goto]"]')
          expect(ul).to have_css('li .govuk-select[name="forms_routes_input[routes_attributes][1][goto]"]')
        end
      end
    end

    it "has a single select field for pages with only one route input" do
      render_page
      expect(rendered).to have_css('li[id="page-2"]') do |dd|
        expect(dd).to have_no_css("ul, li")
        expect(dd).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][2][goto]"]')
      end
    end

    it "has options for where the route should go to for each select field" do
      render_page

      def select_options(select_field)
        select_field.find_all("option").map { [it["value"], it.text] }
      end

      expect(rendered).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][0][goto]"]') do |field|
        expect(select_options(field)).to eq [
          ["default", "2. #{pages.second.question_text}"],
          ["page_103", "3. #{pages.third.question_text}"],
          ["end_of_form", "End of the form"],
        ]
      end

      expect(rendered).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][1][goto]"]') do |field|
        expect(select_options(field)).to eq [
          ["default", "2. #{pages.second.question_text}"],
          ["page_103", "3. #{pages.third.question_text}"],
          ["end_of_form", "End of the form"],
        ]
      end

      expect(rendered).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][2][goto]"]') do |field|
        expect(select_options(field)).to eq [
          ["default", "3. #{pages.third.question_text}"],
          ["end_of_form", "End of the form"],
        ]
      end
    end

    it "shows the selected goto page for the route" do
      render_page

      expect(rendered).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][0][goto]"]') do |field|
        expect(field).to have_css("option[selected]") do |option|
          expect(option["value"]).to eq "page_103"
        end
      end

      expect(rendered).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][1][goto]"]') do |field|
        expect(field).to have_css("option[selected]") do |option|
          expect(option["value"]).to eq "default"
        end
      end
    end

    context "when the route goes to the next page" do
      let(:pages) do
        [
          build_stubbed(
            :page,
            id: 101,
            routing_conditions: [
              build_stubbed(
                :condition,
                routing_page_id: 101,
                goto_page_id: 102,
                answer_value: nil,
              ),
            ],
          ),
          build_stubbed(:page, id: 102),
          build_stubbed(:page, id: 103),
        ]
      end

      it "shows the selected goto page for the route" do
        render_page

        expect(rendered).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][0][goto]"]') do |field|
          expect(field).to have_css("option", count: 3)
          expect(field).to have_no_css("option[selected]") # if no option is has the selected attribute, the first option will be selected by default
          expect(field.first("option")["value"]).to eq "default"
        end
      end
    end

    context "when the route goes to a page before the routing page" do
      let(:pages) do
        [
          build_stubbed(:page, id: 101),
          build_stubbed(
            :page,
            id: 102,
            routing_conditions: [
              build_stubbed(
                :condition,
                routing_page_id: 102,
                goto_page_id: 101,
                answer_value: nil,
              ),
            ],
          ),
          build_stubbed(:page, id: 103),
        ]
      end

      it "shows the selected goto page for the route" do
        render_page

        expect(rendered).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][1][goto]"]') do |field|
          expect(field).to have_css("option[selected]") do |option|
            expect(option["value"]).to eq "page_101"
          end
        end
      end

      context "when the routing page is the final page" do
        let(:pages) do
          [
            build_stubbed(:page, id: 101),
            build_stubbed(:page, id: 102),
            build_stubbed(
              :page,
              id: 103,
              routing_conditions: [
                build_stubbed(
                  :condition,
                  routing_page_id: 103,
                  goto_page_id: 101,
                  answer_value: nil,
                ),
              ],
            ),
          ]
        end

        let(:routes_input) do
          build(:routes_input, form:).assign_form_values.tap do |routes_input|
            routes_input.routes.each { |route| allow(route).to receive(:invalid?).and_return(true) }
          end
        end

        it "shows the selected goto page for the route" do
          render_page

          expect(rendered).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][2][goto]"]') do |field|
            expect(field).to have_css("option[selected]") do |option|
              expect(option["value"]).to eq "page_101"
            end
          end
        end
      end
    end

    context "when the final page is a selection page" do
      let(:pages) do
        [
          build_stubbed(:page, id: 101),
          build_stubbed(:page, id: 102),
          build_stubbed(
            :page,
            :with_selection_settings,
            id: 103,
            routing_conditions: [
              build_stubbed(
                :condition,
                routing_page_id: 103,
                goto_page_id: 101,
                answer_value: "Option 1",
              ),
            ],
          ),
        ]
      end

      let(:routes_input) do
        build(:routes_input, form:).assign_form_values.tap do |routes_input|
          routes_input.routes.each { |route| allow(route).to receive(:invalid?).and_return(true) }
        end
      end

      it "shows the selected goto page for the route" do
        render_page

        expect(rendered).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][1][goto]"]') do |field|
          expect(field).to have_css("option[selected]") do |option|
            expect(option["value"]).to eq "default"
          end
        end
      end

      it "has a button for adding exit pages" do
        render_page
        expect(rendered).to have_button("Add an exit page")
        expect(rendered).to have_css("button[name='new_exit_page'][value='#{pages.last.id}']")
      end
    end

    context "when a page is a select from a list question" do
      let(:pages) do
        [
          build_stubbed(:page, :with_selection_settings, id: 101, selection_options:, routing_conditions:),
          build_stubbed(:page, id: 102),
          build_stubbed(:page, id: 103),
        ]
      end

      let(:selection_options) do
        [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }]
      end

      let(:routing_conditions) do
        []
      end

      it "has inputs for each answer option" do
        render_page

        expect(rendered).to have_css("ol.app-routes-list") do |ol|
          li = ol.find_all("> li")

          expect(li[0]).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][0][goto]"]')
          expect(li[0]).to have_css('input[name="forms_routes_input[routes_attributes][0][page_id]"][value="101"]', visible: :hidden)
          expect(li[0]).to have_css('input[name="forms_routes_input[routes_attributes][0][answer_value]"][value="Yes"]', visible: :hidden)

          expect(li[0]).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][1][goto]"]')
          expect(li[0]).to have_css('input[name="forms_routes_input[routes_attributes][1][page_id]"][value="101"]', visible: :hidden)
          expect(li[0]).to have_css('input[name="forms_routes_input[routes_attributes][1][answer_value]"][value="No"]', visible: :hidden)

          expect(li[1]).to have_css('.govuk-select[name="forms_routes_input[routes_attributes][2][goto]"]')
          expect(li[1]).to have_css('input[name="forms_routes_input[routes_attributes][2][page_id]"][value="102"]', visible: :hidden)

          expect(li[2]).to have_no_css(".govuk-select")
        end
      end

      it "has a button for adding exit pages" do
        render_page
        expect(rendered).to have_button("Add an exit page")
        expect(rendered).to have_css("button[name='new_exit_page'][value='#{pages.first.id}']")
      end

      context "with more than 10 options" do
        let(:selection_options) do
          (1..11).map do |i|
            { name: "Option #{i}", value: "Option #{i}" }
          end
        end

        it "has one route input for that question" do
          render_page

          expect(rendered).to have_css("ol.app-routes-list") do |ol|
            li = ol.find_all("> li")

            expect(li[0]).to have_css(".govuk-select", count: 1)
            expect(li[1]).to have_css(".govuk-select", count: 1)
            expect(li[2]).to have_no_css(".govuk-select")
          end
        end

        it "does not have a button for adding exit pages" do
          render_page
          expect(rendered).to have_no_button("Add an exit page")
          expect(rendered).to have_no_css("button[name='new_exit_page'][value='#{pages.first.id}']")
        end

        context "with a generic routing condition" do
          let(:routing_conditions) do
            [
              build_stubbed(:condition, routing_page_id: 101, goto_page_id: 103, answer_value: nil),
            ]
          end

          it "has one route input for that question" do
            render_page

            expect(rendered).to have_css("ol.app-routes-list") do |ol|
              li = ol.find_all("> li")

              expect(li[0]).to have_css(".govuk-select", count: 1)
              expect(li[1]).to have_css(".govuk-select", count: 1)
              expect(li[2]).to have_no_css(".govuk-select")
            end
          end

          it "does not have a button for adding exit pages" do
            render_page
            expect(rendered).to have_no_button("Add an exit page")
            expect(rendered).to have_no_css("button[name='new_exit_page'][value='#{pages.first.id}']")
          end
        end

        context "with existing routing conditions" do
          let(:routing_conditions) do
            [
              build_stubbed(:condition, routing_page_id: 101, goto_page_id: 103, answer_value: "Option 5"),
              build_stubbed(:condition, routing_page_id: 101, skip_to_end: true, answer_value: "Option 10"),
            ]
          end

          it "has inputs for each selection option with a condition and a dropdown for the default route" do
            render_page

            expect(rendered).to have_css("ol.app-routes-list") do |ol|
              li = ol.find_all("> li")

              expect(li[0]).to have_css(".govuk-select", count: 3)
              expect(li[1]).to have_css(".govuk-select", count: 1)
              expect(li[2]).to have_no_css(".govuk-select")
            end
          end

          it "has a button for adding exit pages" do
            render_page
            expect(rendered).to have_button("Add an exit page")
            expect(rendered).to have_css("button[name='new_exit_page'][value='#{pages.first.id}']")
          end
        end

        it "has a button for adding routes" do
          render_page
          expect(rendered).to have_button("Add a route from an option from question 1", name: "new_route", value: pages.first.id)
        end

        context "when some options already have routing conditions" do
          let(:routing_conditions) do
            [
              build_stubbed(:condition, routing_page_id: 101, goto_page_id: 103, answer_value: "Option 5"),
            ]
          end

          it "shows a dropdown for all other options" do
            render_page
            expect(rendered).to have_text("All other options, go to:")
            expect(rendered).to have_css(".govuk-select")
          end
        end

        context "when all options have individual routes" do
          let(:routing_conditions) do
            (1..11).map do |i|
              build_stubbed(:condition, routing_page_id: 101, goto_page_id: 103, answer_value: "Option #{i}")
            end
          end

          it "does not show the default route text" do
            render_page
            expect(rendered).to have_no_text("All other options go to")
          end
        end
      end
    end
  end

  context "when the page has an exit page" do
    let!(:pages) do
      [
        create(
          :page,
          id: 101,
        ),
        create(:page, id: 102),
        create(:page, id: 103),
      ]
    end
    let!(:exit_page) { create(:exit_page, id: 884, question_page_id: pages.first.id, heading: "Can't continue", markdown: "You can't continue") }
    let!(:another_exit_page) { create(:exit_page, id: 999, question_page_id: pages.first.id, heading: "Stop using this form", markdown: "You can't continue") }

    it "has links to the exit pages" do
      render_page
      expect(rendered).to have_css("h3", text: "Question 1’s exit pages", normalize_ws: true)
      expect(rendered).to have_link("Exit page 1: Can't continue", href: edit_exit_page_path(form.id, pages.first.id, exit_page.id))
      expect(rendered).to have_link("Exit page 2: Stop using this form", href: edit_exit_page_path(form.id, pages.first.id, another_exit_page.id))
    end
  end

  context "when there are not enough pages" do
    let(:pages) do
      [
        build_stubbed(:page, id: 101),
      ]
    end

    it "shows a warning heading in an inset text block" do
      render_page
      expect(rendered).to have_css(".govuk-inset-text h2", text: "You cannot add any routes yet")
    end

    it "shows a warning message" do
      render_page
      expect(rendered).to have_text("You need more than one question in your form before you can add any routes.")
    end

    it "shows the using routes details component" do
      render_page
      expect(rendered).to have_text("Using routes")
    end

    it "shows a link to the question pages" do
      render_page
      expect(rendered).to have_link("Back to your questions", href: form_pages_path(form.id))
    end
  end
end
