require "rails_helper"

RSpec.describe Routes::BuildService do
  let(:form) { create(:form, pages:) }
  let(:pages) { [] }
  let(:service) { described_class.new(form:) }

  describe "#build_routes" do
    context "when the form has no pages" do
      it "returns an empty array" do
        expect(service.build_routes).to be_empty
      end
    end

    context "when the form has pages" do
      let(:pages) do
        create_list(:page, 3) do |page, i|
          page.id = i + 1
          page.position = i + 1
          page.question_text = "Page #{i + 1}"
        end
      end

      context "with a generic (non-selection) page" do
        it "builds a single route input for each page" do
          routes = service.build_routes
          expect(routes.length).to eq(3)

          route_for_page1 = routes.first
          expect(route_for_page1).to be_a(Forms::RouteInput)
          expect(route_for_page1.page_id).to eq(pages.first.id)
        end

        it "sets the goto value to DefaultValue by default" do
          route_for_page1 = service.build_routes.first
          expect(route_for_page1.goto).to eq(GotoValue::DefaultValue.new)
        end

        context "when a condition exists for the generic page" do
          let!(:conditions) do
            [
              create(:condition, form:, routing_page: pages.first, goto_page_id: pages.third.id, answer_value: nil),
            ]
          end

          it "sets the condition ID on the route input" do
            route_for_page1 = service.build_routes.first
            expect(route_for_page1.id).to eq(conditions.first.id)
          end

          it "sets the goto value to the condition's goto_page_id" do
            route_for_page1 = service.build_routes.first
            expect(route_for_page1.goto).to eq(GotoValue::Page.new(pages.third.id))
          end
        end

        context "when a condition exists to skip to the end" do
          before do
            create(:condition, form:, routing_page: pages.first, skip_to_end: true, answer_value: nil)
          end

          it "sets the goto value to 'check_your_answers'" do
            route_for_page1 = service.build_routes.first
            expect(route_for_page1.goto).to eq(GotoValue::EndOfFormValue.new)
          end
        end

        context "when a condition goes to the next page" do
          before do
            create(:condition, form:, routing_page: pages.first, goto_page: pages.second, answer_value: nil)
          end

          it "sets the goto value to DefaultValue since it matches the natural next page" do
            route_for_page1 = service.build_routes.first
            expect(route_for_page1.goto).to eq(GotoValue::DefaultValue.new)
          end

          it "has a goto option for each page after" do
            route_for_page1 = service.build_routes.first
            expect(route_for_page1.goto_options.length).to eq 3
          end
        end
      end

      context "with a selection page (radios)" do
        let(:selection_options) { [{ "name" => "Yes", "value" => "Yes" }, { "name" => "No", "value" => "No" }] }
        let!(:pages) do
          [
            create(:page, :with_selection_settings, id: 1, position: 1, selection_options:),
            create(:page, id: 2, position: 2),
            create(:page, id: 3, position: 3),
          ]
        end

        it "builds a route input for each option on the selection page" do
          routes = service.build_routes
          expect(routes.length).to eq(4) # 2 for page 1 options, 1 for page 2, 1 for page 3

          routes_for_page1 = routes.select { |r| r.page_id == pages.first.id }
          expect(routes_for_page1.length).to eq(2) # 'Yes' and 'No' options

          route_for_yes = routes_for_page1.find { |r| r.answer_value == "Yes" }
          route_for_no = routes_for_page1.find { |r| r.answer_value == "No" }

          expect(route_for_yes).not_to be_nil
          expect(route_for_no).not_to be_nil
        end

        context "when the selection page has more than 10 options" do
          let(:selection_options) do
            (1..11).map do |i|
              { name: "Option #{i}", value: "Option #{i}" }
            end
          end

          it "builds a single route input for the selection page" do
            routes = service.build_routes

            expect(routes.length).to eq(3)
            expect(routes).to all be_a(Forms::RouteInput)
            expect(routes.filter { it.page_id == pages.first.id }.length).to eq(1)
          end

          context "and has a generic route" do
            before do
              pages.first.routing_conditions << create(:condition, routing_page_id: pages.first.id, goto_page_id: pages.third.id, answer_value: nil)
            end

            it "builds a single route input for the selection page" do
              routes = service.build_routes

              expect(routes.length).to eq(3)
              expect(routes).to all be_a(Forms::RouteInput)
              expect(routes.filter { it.page_id == pages.first.id }.length).to eq(1)
            end
          end

          context "and has existing routing conditions" do
            before do
              pages.first.routing_conditions << [
                create(:condition, routing_page_id: pages.first.id, answer_value: "Option 1", goto_page_id: pages.third.id),
                create(:condition, routing_page_id: pages.first.id, answer_value: "Option 11", skip_to_end: true),
              ]

              pages.each(&:reload)
            end

            it "builds a route input for each option with a condition" do
              routes = service.build_routes

              expect(routes.length).to eq(5)
              expect(routes).to all be_a(Forms::RouteInput)

              page1_routes = routes.filter { it.page_id == pages.first.id }
              expect(page1_routes.length).to eq(3)
            end

            it "builds a route input for the default route" do
              routes = service.build_routes

              default_route = routes.find { it.answer_value.nil? }
              expect(default_route).not_to be_nil
            end
          end
        end

        context "when the selection page is optional" do
          let(:pages) do
            [
              create(:page, :selection_with_none_of_the_above_question, id: 1, position: 1),
              create(:page, id: 2, position: 2),
              create(:page, id: 3, position: 3),
            ]
          end

          it "includes a 'None of the above' option" do
            routes_for_page1 = service.build_routes.select { |r| r.page_id == pages.first.id }
            expect(routes_for_page1.length).to eq(3) # 'Yes', 'No', and 'None of the above'

            none_of_the_above_route = routes_for_page1.find { |r| r.answer_value == "none_of_the_above" }
            expect(none_of_the_above_route).not_to be_nil
            expect(none_of_the_above_route.label_text).to eq("If option 3 (None of the above), go to:")
          end
        end

        context "with conditions for selection options" do
          let!(:conditions) do
            [
              create(:condition, routing_page_id: pages.first.id, answer_value: "Yes", goto_page_id: pages.third.id),
              create(:condition, routing_page_id: pages.first.id, answer_value: "No", skip_to_end: true),
            ]
          end

          it "assigns the correct goto values based on the conditions" do
            routes_for_page1 = service.build_routes.select { |r| r.page_id == pages.first.id }
            route_for_yes = routes_for_page1.find { |r| r.answer_value == "Yes" }
            route_for_no = routes_for_page1.find { |r| r.answer_value == "No" }

            expect(route_for_yes.goto).to eq(GotoValue::Page.new(pages.third.id))
            expect(route_for_no.goto).to eq(GotoValue::EndOfFormValue.new)
          end

          it "assigns correct condition IDs" do
            routes_for_page1 = service.build_routes.select { |r| r.page_id == pages.first.id }
            condition_for_yes = conditions.find { |c| c.answer_value == "Yes" }
            condition_for_no = conditions.find { |c| c.answer_value == "No" }

            route_for_yes = routes_for_page1.find { |r| r.answer_value == "Yes" }
            route_for_no = routes_for_page1.find { |r| r.answer_value == "No" }

            expect(route_for_yes.id).to eq(condition_for_yes.id)
            expect(route_for_no.id).to eq(condition_for_no.id)
          end
        end

        context "when the selection page is the last page in the form" do
          let!(:pages) do
            [
              create(:page, id: 1, position: 1),
              create(:page, id: 2, position: 2),
              create(:page, :with_selection_settings, id: 3, position: 3, selection_options:),
            ]
          end

          context "with condition for selection options that route backwards" do
            let!(:conditions) do
              [
                create(:condition, routing_page_id: pages.last.id, answer_value: "Yes", goto_page_id: pages.first.id),
              ]
            end

            it "sets the condition ID on the route input" do
              routes = service.build_routes.select { |r| r.page_id == pages.last.id }
              route = routes.find { |r| r.answer_value == "Yes" }

              expect(route.id).to eq(conditions.sole.id)
            end

            it "assigns the correct goto value based on the condition" do
              routes = service.build_routes.select { |r| r.page_id == pages.last.id }
              route = routes.find { |r| r.answer_value == "Yes" }

              expect(route.goto).to eq(GotoValue::Page.new(pages.first.id))
            end

            it "includes the goto page in the goto options" do
              routes = service.build_routes.select { |r| r.page_id == pages.last.id }
              route = routes.find { |r| r.answer_value == "Yes" }

              expect(route.goto_options).to eq(
                service.options_for_goto_page(pages.last, GotoValue::Page.new(pages.first.id)),
              )
            end
          end
        end

        context "with exit page conditions" do
          let!(:conditions) do
            [
              create(:condition, form:, routing_page: pages.first, exit_page_id: exit_page.id, answer_value: "Yes"),
            ]
          end
          let(:exit_page) { create(:exit_page, heading: "exit", markdown: "asjdkla") }

          it "assigns the correct goto values based on the conditions" do
            routes_for_page1 = service.build_routes.select { |r| r.page_id == pages.first.id }
            route_for_yes = routes_for_page1.find { |r| r.answer_value == "Yes" }

            expect(routes_for_page1.length).to eq(2)
            expect(route_for_yes.goto).to eq(GotoValue::ExitPage.new(exit_page.id))
          end

          it "assigns correct condition IDs" do
            routes_for_page1 = service.build_routes.select { |r| r.page_id == pages.first.id }
            condition_for_yes = conditions.find { |c| c.answer_value == "Yes" }

            route_for_yes = routes_for_page1.find { |r| r.answer_value == "Yes" }

            expect(route_for_yes.id).to eq(condition_for_yes.id)
          end
        end
      end

      context "with a selection page (checkboxes)" do
        let(:pages) do
          [
            create(:page, :with_selection_settings, id: 1, position: 1, answer_settings: { only_one_option: "false" }),
            create(:page, id: 2, position: 2),
          ]
        end

        it "treats it as a generic page and builds one route" do
          # Checkbox pages (only_one_option == "false") do not support answer-level routing,
          # so they should be treated like generic pages.
          routes = service.build_routes
          expect(routes.length).to eq(2) # One for page 1, one for page 2

          route_for_page1 = routes.first
          expect(route_for_page1).to be_a(Forms::RouteInput)
          expect(route_for_page1.page_id).to eq(pages.first.id)
          expect(route_for_page1.answer_value).to be_nil
          expect(route_for_page1.label_text).to eq("After question #{pages.first.position}, go to:")
        end
      end
    end
  end

  describe "#options_for_goto_page" do
    let(:pages) do
      create_list(:page, 3) do |page, i|
        page.id = 101 + i
        page.position = i + 1
        page.question_text = "question #{i + 1}"
      end
    end

    context "when the page has no next page" do
      it "returns the end of the form option" do
        expected_options = [["End of the form", GotoValue::EndOfFormValue.new]]

        expect(service.options_for_goto_page(pages.third)).to match_array(expected_options)
      end

      context "when there is a selected page" do
        it "returns the selected page and end of the form options" do
          expected_options = [
            ["1. question 1", GotoValue::Page.new(pages.first.id)],
            ["End of the form", GotoValue::EndOfFormValue.new],
          ]

          expect(service.options_for_goto_page(pages.third, GotoValue::Page.new(pages.first.id))).to match_array(expected_options)
        end
      end

      context "when the page has exit pages" do
        let(:pages) do
          create_list(:page, 3) do |page, i|
            page.position = i + 1
            page.question_text = "question #{i + 1}"
          end
        end
        let!(:exit_page) { create(:exit_page, question_page: pages.third, heading: "Sorry, you cannot use this service") }

        it "includes the exit pages in the options" do
          expected_options = [
            ["Exit page 1: Sorry, you cannot use this service", GotoValue::ExitPage.new(exit_page.id)],
            ["End of the form", GotoValue::EndOfFormValue.new],
          ]

          expect(service.options_for_goto_page(pages.third)).to match_array(expected_options)
        end
      end

      context "when the page has a default route to an exit page" do
        let(:pages) do
          create_list(:page, 3) do |page, i|
            page.position = i + 1
            page.question_text = "question #{i + 1}"
          end
        end
        let!(:exit_page) { create(:exit_page, question_page: pages.third, heading: "Sorry, you cannot use this service") }

        before do
          pages.third.routing_conditions << build(:condition, routing_page: pages.third, exit_page_id: exit_page.id, answer_value: nil)
        end

        it "returns concrete values for all options" do
          expected_options = [
            ["Exit page 1: Sorry, you cannot use this service", GotoValue::ExitPage.new(exit_page.id)],
            ["End of the form", GotoValue::EndOfFormValue.new],
          ]

          expect(service.options_for_goto_page(pages.third)).to match_array(expected_options)
        end

        context "when for_default_route is true" do
          it "includes DefaultValue for the end of the form option" do
            expected_options = [
              ["Exit page 1: Sorry, you cannot use this service", GotoValue::ExitPage.new(exit_page.id)],
              ["End of the form", GotoValue::DefaultValue.new],
            ]

            expect(service.options_for_goto_page(pages.third, nil, for_default_route: true)).to match_array(expected_options)
          end
        end
      end

      context "when the page has a default route with skip_to_end" do
        let(:pages) do
          create_list(:page, 3) do |page, i|
            page.position = i + 1
            page.question_text = "question #{i + 1}"
          end
        end

        before do
          pages.third.routing_conditions << build(:condition, routing_page: pages.third, skip_to_end: true, answer_value: nil)
        end

        it "returns the end of the form option with EndOfFormValue" do
          expected_options = [
            ["End of the form", GotoValue::EndOfFormValue.new],
          ]

          expect(service.options_for_goto_page(pages.third)).to match_array(expected_options)
        end
      end

      context "when the selected value is not a page (e.g. an exit page)" do
        it "does not raise an error" do
          expect { service.options_for_goto_page(pages.third, GotoValue::ExitPage.new(999)) }.not_to raise_error
        end
      end
    end

    it "returns a list of all possible goto options" do
      options = service.options_for_goto_page(pages.first)

      expect(options).to eq [
        ["2. #{pages.second.question_text}", GotoValue::Page.new(pages.second.id)],
        ["3. #{pages.third.question_text}", GotoValue::Page.new(pages.third.id)],
        ["End of the form", GotoValue::EndOfFormValue.new],
      ]
    end

    it "does not replace any option with DefaultValue" do
      options = service.options_for_goto_page(pages.first)
      default_option = options.find { |opt| opt[1] == GotoValue::DefaultValue.new }

      expect(default_option).to be_nil
    end

    it "does not include the current page in the options" do
      options = service.options_for_goto_page(pages.first)
      page_ids = options.map { it.second.respond_to?(:page_id) && it.second.page_id }

      expect(page_ids).not_to include(pages.first.id)
    end

    it "does not include pages before the current page in the options" do
      options = service.options_for_goto_page(pages.second)

      expect(options).to eq [
        ["3. #{pages.third.question_text}", GotoValue::Page.new(pages.third.id)],
        ["End of the form", GotoValue::EndOfFormValue.new],
      ]
    end

    context "when there is a selected goto page and the goto page is before the current page" do
      it "includes the goto page in the options" do
        options = service.options_for_goto_page(pages.second, GotoValue::Page.new(pages.first.id))

        expect(options).to eq [
          ["1. #{pages.first.question_text}", GotoValue::Page.new(pages.first.id)],
          ["3. #{pages.third.question_text}", GotoValue::Page.new(pages.third.id)],
          ["End of the form", GotoValue::EndOfFormValue.new],
        ]
      end
    end

    context "when the page has a default route condition to a page that is not the next page in the form" do
      let(:pages) do
        create_list(:page, 3) do |page, i|
          page.id = 101 + i
          page.position = i + 1
          page.question_text = "question #{i + 1}"
        end
      end

      before do
        pages.first.routing_conditions << build(:condition, routing_page: pages.first, goto_page: pages.third, answer_value: nil)
      end

      it "returns concrete values for all options" do
        options = service.options_for_goto_page(pages.first)

        expect(options).to eq [
          ["2. #{pages.second.question_text}", GotoValue::Page.new(pages.second.id)],
          ["3. #{pages.third.question_text}", GotoValue::Page.new(pages.third.id)],
          ["End of the form", GotoValue::EndOfFormValue.new],
        ]
      end
    end

    context "when for_default_route is true and the page has a default route condition to a page that is not the next page in the form" do
      let(:pages) do
        create_list(:page, 3) do |page, i|
          page.id = 101 + i
          page.position = i + 1
          page.question_text = "question #{i + 1}"
        end
      end

      before do
        pages.first.routing_conditions << build(:condition, routing_page: pages.first, goto_page: pages.third, answer_value: nil)
      end

      it "assigns DefaultValue to the next page option only" do
        options = service.options_for_goto_page(pages.first, nil, for_default_route: true)

        expect(options).to eq [
          ["2. #{pages.second.question_text}", GotoValue::DefaultValue.new],
          ["3. #{pages.third.question_text}", GotoValue::Page.new(pages.third.id)],
          ["End of the form", GotoValue::EndOfFormValue.new],
        ]
      end
    end

    context "when the page has a default route condition with skip_to_end" do
      let(:pages) do
        create_list(:page, 3) do |page, i|
          page.id = 101 + i
          page.position = i + 1
          page.question_text = "question #{i + 1}"
        end
      end

      before do
        pages.first.routing_conditions << build(:condition, routing_page: pages.first, skip_to_end: true, answer_value: nil)
      end

      it "returns concrete values for all options" do
        options = service.options_for_goto_page(pages.first)

        expect(options).to eq [
          ["2. #{pages.second.question_text}", GotoValue::Page.new(pages.second.id)],
          ["3. #{pages.third.question_text}", GotoValue::Page.new(pages.third.id)],
          ["End of the form", GotoValue::EndOfFormValue.new],
        ]
      end
    end
  end

  describe "#build_new_route" do
    let(:pages) { create_list(:page, 3, :with_selection_settings) }

    it "returns a RouteInput with goto_options and answer_options" do
      route_input = service.build_new_route(pages.first)

      expect(route_input).to be_a(Forms::RouteInput)
      expect(route_input.page_id).to eq(pages.first.id)
      expect(route_input.page).to eq(pages.first)
      expect(route_input.goto_options).to be_present
      expect(route_input.answer_options).to be_present
    end

    it "includes exit pages in goto_options" do
      exit_page = create(:exit_page, question_page: pages.first, heading: "Cannot continue", markdown: "You cannot continue")

      route_input = service.build_new_route(pages.first.reload)

      exit_page_option = route_input.goto_options.find { |_, v| v.is_a?(GotoValue::ExitPage) }
      expect(exit_page_option).to be_present
      expect(exit_page_option.first).to eq("Exit page 1: Cannot continue")
      expect(exit_page_option.second).to eq(GotoValue::ExitPage.new(exit_page.id))
    end
  end

  describe "#create_route_from_params" do
    let(:pages) { create_list(:page, 3, :with_selection_settings) }

    context "with valid params" do
      context "with goto set to a page" do
        it "creates a condition and returns a valid route_input" do
          route_input = service.create_route_from_params(pages.first, { answer_value: "Option 1", goto: "page_#{pages.last.id}" })

          expect(route_input).to be_valid
          condition = Condition.last
          expect(condition.routing_page_id).to eq(pages.first.id)
          expect(condition.answer_value).to eq("Option 1")
          expect(condition.goto_page_id).to eq(pages.last.id)
          expect(condition.skip_to_end).to be false
        end
      end

      context "with goto set to the end of the form" do
        it "creates a condition with skip_to_end" do
          route_input = service.create_route_from_params(pages.first, { answer_value: "Option 1", goto: "end_of_form" })

          expect(route_input).to be_valid
          condition = Condition.last
          expect(condition.skip_to_end).to be true
          expect(condition.goto_page_id).to be_nil
        end
      end

      context "with goto set to an exit page" do
        let!(:exit_page) { create(:exit_page, question_page: pages.first) }

        it "creates a condition with exit_page_id" do
          route_input = service.create_route_from_params(pages.first, { answer_value: "Option 1", goto: "exit_page_#{exit_page.id}" })

          expect(route_input).to be_valid
          condition = Condition.last
          expect(condition.exit_page_id).to eq(exit_page.id)
          expect(condition.goto_page_id).to be_nil
          expect(condition.skip_to_end).to be false
        end
      end
    end

    context "with invalid params" do
      it "returns an invalid route_input and does not create a condition" do
        expect {
          route_input = service.create_route_from_params(pages.first, { answer_value: "", goto: "" })
          expect(route_input).not_to be_valid
        }.not_to(change(Condition, :count))
      end
    end

    context "when new route params are blank and existing routes have changed" do
      let!(:existing_condition) do
        create(:condition, routing_page_id: pages.first.id, check_page_id: pages.first.id,
                           goto_page_id: pages.second.id, answer_value: "Option 1")
      end

      let(:changed_existing_route) do
        Forms::RouteInput.new(
          page_id: pages.first.id,
          page: pages.first,
          answer_value: "Option 1",
          goto: GotoValue::Page.new(pages.last.id),
          goto_options: service.options_for_goto_page(pages.first),
        )
      end

      it "returns a valid route_input" do
        route_input = service.create_route_from_params(
          pages.first,
          { answer_value: "", goto: "" },
          existing_routes: [changed_existing_route],
        )
        expect(route_input).to be_valid
      end

      it "syncs the existing route changes" do
        service.create_route_from_params(
          pages.first,
          { answer_value: "", goto: "" },
          existing_routes: [changed_existing_route],
        )
        existing_condition.reload
        expect(existing_condition.goto_page_id).to eq(pages.last.id)
      end

      it "does not create a new condition" do
        expect {
          service.create_route_from_params(
            pages.first,
            { answer_value: "", goto: "" },
            existing_routes: [changed_existing_route],
          )
        }.not_to change(Condition, :count)
      end
    end

    context "when new route params are blank and existing routes have not changed" do
      let(:existing_condition) do
        create(:condition, routing_page_id: pages.first.id, check_page_id: pages.first.id,
                           goto_page_id: pages.second.id, answer_value: "Option 1")
      end

      let(:unchanged_existing_route) do
        existing_condition

        Forms::RouteInput.new(
          page_id: pages.first.id,
          page: pages.first,
          answer_value: "Option 1",
          goto: GotoValue::Page.new(pages.second.id),
          goto_options: service.options_for_goto_page(pages.first),
        )
      end

      it "returns an invalid route_input with presence errors" do
        route_input = service.create_route_from_params(
          pages.first,
          { answer_value: "", goto: "" },
          existing_routes: [unchanged_existing_route],
        )
        expect(route_input).not_to be_valid
        expect(route_input.errors[:answer_value]).to be_present
        expect(route_input.errors[:goto]).to be_present
      end
    end

    context "when new route params are blank and an existing route is changed to default" do
      let!(:existing_condition) do
        create(:condition, routing_page_id: pages.first.id, check_page_id: pages.first.id,
                           goto_page_id: pages.last.id, answer_value: "Option 1")
      end

      let(:default_existing_route) do
        Forms::RouteInput.new(
          page_id: pages.first.id,
          page: pages.first,
          answer_value: "Option 1",
          goto: GotoValue::DefaultValue.new,
          goto_options: service.options_for_goto_page(pages.first),
        )
      end

      it "returns a valid route_input and destroys the condition" do
        route_input = service.create_route_from_params(
          pages.first,
          { answer_value: "", goto: "" },
          existing_routes: [default_existing_route],
        )
        expect(route_input).to be_valid
        expect(Condition.exists?(existing_condition.id)).to be false
      end
    end
  end
end
