require "rails_helper"

RSpec.describe PageListComponent::View, type: :component do
  let(:form) { create :form }
  let(:pages) { form.reload.pages }
  let(:page_list_component) { described_class.new(pages:, form:) }

  describe "rendering component" do
    context "when there are no pages" do
      before do
        render_inline(page_list_component)
      end

      it "is blank" do
        expect(page).to have_no_css("*")
      end
    end

    context "when the form has a single page" do
      let!(:single_page) { create :page, form: }

      before do
        render_inline(page_list_component)
      end

      it "renders the question number" do
        expect(page).to have_css("dt.govuk-summary-list__key", text: single_page.position.to_s)
      end

      it "renders question title" do
        expect(page).to have_text(single_page.question_text.to_s)
      end

      it "renders link" do
        expect(page).to have_link("Edit")
      end

      it "does not have re-ordering buttons" do
        expect(page).to have_no_button("Move up")
        expect(page).to have_no_button("Move down")
      end

      it "includes the page id in the id for the row" do
        expect(page).to have_css "#page_#{single_page.id}.govuk-summary-list__row"
      end
    end

    context "when the form has multiple pages" do
      let(:form) { create :form, :ready_for_routing }
      let(:first_page) { form.pages.first }
      let(:second_page) { form.pages.second }
      let(:third_page) { form.pages.third }
      let(:fourth_page) { form.pages.fourth }

      context "when there are no conditions" do
        before do
          render_inline(page_list_component)
        end

        it "renders the question numbers" do
          expect(page).to have_css("dt.govuk-summary-list__key", text: first_page.position)
          expect(page).to have_css("dt.govuk-summary-list__key", text: second_page.position)
        end

        it "renders a move up link" do
          expect(page).to have_button("Move up")
        end

        it "renders a move down link" do
          expect(page).to have_button("Move down")
        end

        it "includes the page id in the id for each row" do
          expect(page).to have_css "#page_#{first_page.id}.govuk-summary-list__row"
          expect(page).to have_css "#page_#{second_page.id}.govuk-summary-list__row"
        end

        it "conditions section is not present" do
          expect(page).to have_css(".govuk-summary-list__row", count: pages.length)
        end
      end

      context "when the form has conditions" do
        context "when the page has a single condition" do
          let!(:condition) { create :condition, routing_page_id: first_page.id, answer_value: "Option 1", goto_page_id: third_page.id }

          before do
            render_inline(page_list_component)
          end

          it "renders the route summary list key as a singular route" do
            expect(page).to have_css("dt.govuk-summary-list__key", text: /Question #{first_page.position}’s route$/)
          end

          it "renders the condition description" do
            condition_description = "Go to #{third_page.position}, ‘#{third_page.question_text}’ if the answer is:"
            condition_answer_value = "‘#{condition.answer_value}’"

            expect(page).to have_css("dd.govuk-summary-list__value", text: condition_description)
            expect(page).to have_css("li", text: condition_answer_value)
          end

          it "renders link" do
            expect(page).to have_link("Edit", href: routes_path(form_id: form.id, anchor: "page-#{first_page.position}"))
          end

          context "with an error" do
            let!(:condition) { create :condition, routing_page_id: second_page.id, answer_value: "Option 1", goto_page_id: first_page.id }

            it "renders an error message" do
              error_message = I18n.t("errors.routes.page_list.cannot_route_backwards_from_selection_page", question_number: second_page.position, count: 1)
              expect(page).to have_css ".app-page_list__route-text--error", text: error_message
            end
          end
        end

        context "when the page has branching conditions" do
          let!(:first_condition) { create :condition, routing_page_id: first_page.id, answer_value: "Option 1", goto_page_id: third_page.id }
          let!(:second_condition) { create :condition, routing_page_id: first_page.id, answer_value: "Option 2", goto_page_id: fourth_page.id }

          before do
            render_inline(page_list_component)
          end

          it "renders the route summary list key as plural routes" do
            expect(page).to have_css("dt.govuk-summary-list__key", text: /Question #{first_page.position}’s routes$/)
          end

          it "renders the condition description" do
            first_condition_description = "Go to #{third_page.position}, ‘#{third_page.question_text}’ if the answer is:"
            first_condition_answer_value = "‘#{first_condition.answer_value}’"
            second_condition_description = "Go to #{fourth_page.position}, ‘#{fourth_page.question_text}’ if the answer is:"
            second_condition_answer_value = "‘#{second_condition.answer_value}’"

            expect(page).to have_css("dd.govuk-summary-list__value", text: first_condition_description)
            expect(page).to have_css("li", text: first_condition_answer_value)
            expect(page).to have_css("dd.govuk-summary-list__value", text: second_condition_description)
            expect(page).to have_css("li", text: second_condition_answer_value)
          end
        end

        context "when the page has multiple conditions to the same route" do
          let!(:first_condition) { create :condition, routing_page_id: first_page.id, answer_value: "Option 1", goto_page_id: third_page.id }
          let!(:second_condition) { create :condition, routing_page_id: first_page.id, answer_value: "Option 2", goto_page_id: third_page.id }

          before do
            render_inline(page_list_component)
          end

          it "renders the condition description" do
            condition_description = "Go to #{third_page.position}, ‘#{third_page.question_text}’ if the answer is:"
            first_condition_answer_value = "‘#{first_condition.answer_value}’"
            second_condition_answer_value = "‘#{second_condition.answer_value}’"

            expect(page).to have_css("dd.govuk-summary-list__value", text: condition_description)
            expect(page).to have_css("li", text: first_condition_answer_value)
            expect(page).to have_css("li", text: second_condition_answer_value)
          end
        end

        context "when the page has a route to an exit page" do
          let!(:condition) { create :condition, :with_exit_page, routing_page_id: first_page.id, answer_value: "Option 1" }

          before do
            render_inline(page_list_component)
          end

          it "renders the condition description" do
            condition_description = "Go to exit page 1, ‘#{condition.exit_page.heading}’ if the answer is:"
            condition_answer_value = "‘#{condition.answer_value}’"

            expect(page).to have_css("dd.govuk-summary-list__value", text: condition_description)
            expect(page).to have_css("li", text: condition_answer_value)
          end
        end

        context "when the page has routes to multiple exit pages" do
          let!(:first_condition) { create :condition, :with_exit_page, routing_page_id: first_page.id, answer_value: "Option 1" }
          let!(:second_condition) { create :condition, :with_exit_page, routing_page_id: first_page.id, answer_value: "Option 2" }
          let!(:third_condition) do
            create :condition,
                   exit_page_id: second_condition.exit_page.id,
                   routing_page_id: first_page.id, answer_value: "Option 3",
                   exit_page_heading: second_condition.exit_page.heading,
                   exit_page_markdown: second_condition.exit_page.markdown
          end

          before do
            render_inline(page_list_component)
          end

          it "renders the conditions grouped by exit pages with indexing" do
            first_condition_description = "Go to exit page 1, ‘#{first_condition.exit_page.heading}’ if the answer is:"
            first_condition_answer_value = "‘#{first_condition.answer_value}’"
            second_condition_description = "Go to exit page 2, ‘#{second_condition.exit_page.heading}’ if the answer is:"
            second_condition_answer_value = "‘#{second_condition.answer_value}’"
            third_condition_answer_value = "‘#{third_condition.answer_value}’"

            expect(page).to have_css("dd.govuk-summary-list__value", text: first_condition_description)
            expect(page).to have_css("li", text: first_condition_answer_value)
            expect(page).to have_css("dd.govuk-summary-list__value", text: second_condition_description)
            expect(page).to have_css("li", text: second_condition_answer_value)
            expect(page).to have_css("li", text: third_condition_answer_value)
          end
        end

        context "when the page has an unconditional route" do
          let(:form) { create :form, :ready_for_multiple_branches }

          context "when the route is to another page" do
            before do
              create :condition, routing_page_id: first_page.id, goto_page_id: third_page.id

              render_inline(page_list_component)
            end

            it "renders the unconditional route description" do
              unconditional_route_description = "Go to #{third_page.position}, ‘#{third_page.question_text}’"

              expect(page).to have_css("dd.govuk-summary-list__value", text: unconditional_route_description)
            end
          end

          context "when the route skips to the end" do
            before do
              create :condition, routing_page_id: first_page.id, goto_page_id: nil, skip_to_end: true

              render_inline(page_list_component)
            end

            it "renders the unconditional route description" do
              unconditional_route_description = "Go to the end of the form"

              expect(page).to have_css("dd.govuk-summary-list__value", text: unconditional_route_description)
            end
          end

          context "with an error" do
            before do
              create :condition, routing_page_id: third_page.id, goto_page_id: second_page.id

              render_inline(page_list_component)
            end

            it "renders an error message" do
              error_message = I18n.t("errors.routes.page_list.cannot_route_backwards_from_generic_page", question_number: third_page.position)
              expect(page).to have_css ".app-page_list__route-text--error", text: error_message
            end
          end
        end
      end
    end
  end

  describe "class methods" do
    let(:form) { create :form, :with_pages }

    describe "show_up_button" do
      it "returns false when index is 0" do
        expect(page_list_component.show_up_button(0)).to be false
      end

      it "returns true when index is not 0" do
        expect(page_list_component.show_up_button(1)).to be true
      end
    end

    describe "show_down_button" do
      it "returns false for the last page in the list" do
        expect(page_list_component.show_down_button(pages.length - 1)).to be false
      end

      it "returns true for other pages" do
        expect(page_list_component.show_down_button(pages.length - 2)).to be true
      end
    end

    describe "#page_row_id" do
      it "returns the corrrect id text for a given page" do
        expect(page_list_component.page_row_id(pages.second)).to eq "page_#{pages.second.id}"
      end
    end

    describe "#condition_description" do
      context "when condition has all values set" do
        let(:condition) do
          create(
            :condition,
            routing_page_id: pages.first.id,
            check_page_id: pages.first.id,
            answer_value: "Option 1",
            goto_page_id: pages.third.id,
          )
        end

        it "returns complete condition description" do
          expected_text = "If “#{pages.first.question_text}” is answered as “#{condition.answer_value}” go to #{pages.third.position}, “#{pages.third.question_text}”"
          expect(page_list_component.condition_description(condition)).to eq(expected_text)
        end
      end

      context "when answer value is 'none_of_the_above'" do
        let(:condition) do
          create(
            :condition,
            routing_page_id: pages.first.id,
            check_page_id: pages.first.id,
            answer_value: "none_of_the_above",
            goto_page_id: pages.third.id,
          )
        end

        it "returns description with 'None of the above' text" do
          expected_text = "If “#{pages.first.question_text}” is answered as “None of the above” go to #{pages.third.position}, “#{pages.third.question_text}”"
          expect(page_list_component.condition_description(condition)).to eq(expected_text)
        end
      end

      context "when answer value is missing" do
        let(:condition) do
          create(
            :condition,
            routing_page_id: pages.first.id,
            check_page_id: pages.first.id,
            answer_value: nil,
            goto_page_id: pages.third.id,
          )
        end

        it "returns description with error text for missing answer" do
          expected_text = "If “#{pages.first.question_text}” is answered as [Answer not selected] go to #{pages.third.position}, “#{pages.third.question_text}”"
          expect(page_list_component.condition_description(condition)).to eq(expected_text)
        end
      end

      context "when skip_to_end is true" do
        let(:condition) do
          create(
            :condition,
            routing_page_id: pages.first.id,
            check_page_id: pages.first.id,
            answer_value: "Option 1",
            goto_page_id: nil,
            skip_to_end: true,
          )
        end

        it "returns description with 'Check your answers' text" do
          expected_text = "If “#{pages.first.question_text}” is answered as “#{condition.answer_value}” go to the end of the form."
          expect(page_list_component.condition_description(condition)).to eq(expected_text)
        end
      end

      context "when goto page is missing and skip_to_end is false" do
        let(:condition) do
          create(
            :condition,
            routing_page_id: pages.first.id,
            check_page_id: pages.first.id,
            answer_value: "Option 1",
            goto_page_id: nil,
            skip_to_end: false,
          )
        end

        it "returns description with error text for missing goto page" do
          expected_text = "If “#{pages.first.question_text}” is answered as “#{condition.answer_value}” go to [Question not selected]"
          expect(page_list_component.condition_description(condition)).to eq(expected_text)
        end
      end

      context "when showing a secondary_skip" do
        let(:condition) do
          create(
            :condition,
            routing_page_id: pages.second.id,
            check_page_id: pages.first.id,
            answer_value: nil,
            goto_page_id: pages.fourth.id,
          )
        end

        it "returns correct description" do
          expected_text = "After #{pages.second.position}, “#{pages.second.question_text}” go to #{pages.fourth.position}, “#{pages.fourth.question_text}”"
          expect(page_list_component.condition_description(condition)).to eq(expected_text)
        end
      end
    end

    describe "#unconditional_description" do
      context "when goto page is present" do
        let(:condition) do
          create(
            :condition,
            routing_page_id: pages.first.id,
            check_page_id: nil,
            answer_value: nil,
            goto_page_id: pages.third.id,
          )
        end

        it "returns correct description" do
          expected_text = "Go to #{pages.third.position}, ‘#{pages.third.question_text}’"
          expect(page_list_component.unconditional_description(condition)).to eq(expected_text)
        end
      end

      context "when skip_to_end is true" do
        let(:condition) do
          create(
            :condition,
            routing_page_id: pages.first.id,
            check_page_id: nil,
            answer_value: nil,
            goto_page_id: nil,
            skip_to_end: true,
          )
        end

        it "returns correct description" do
          expected_text = "Go to the end of the form"
          expect(page_list_component.unconditional_description(condition)).to eq(expected_text)
        end
      end
    end

    describe "#condition_group_description" do
      let(:group) do
        { group_type:, conditions: [condition] }
      end

      context "when the group is a goto_page group" do
        let(:group_type) { :goto_page }
        let(:condition) { build(:condition, routing_page_id: pages.first.id, goto_page_id: pages.third.id, answer_value: "Option 1") }

        it "returns the correct description" do
          expected_text = "Go to #{pages.third.position}, ‘#{pages.third.question_text}’ if the answer is:"
          expect(page_list_component.condition_group_description(group)).to eq(expected_text)
        end
      end

      context "when the group is a skip to end group" do
        let(:group_type) { :skip_to_end }
        let(:condition) { build(:condition, skip_to_end: true, answer_value: "Option 1") }

        it "returns the correct description" do
          expected_text = "Go to the end of the form if the answer is:"
          expect(page_list_component.condition_group_description(group)).to eq(expected_text)
        end
      end

      context "when the group is an exit page group" do
        let(:group) do
          { group_type:, exit_page_index: 1, conditions: [condition] }
        end

        let(:group_type) { :exit_page }
        let(:condition) { create(:condition, :with_exit_page, answer_value: "Option 1") }

        it "returns the correct description" do
          expected_text = "Go to exit page 1, ‘#{condition.exit_page.heading}’ if the answer is:"
          expect(page_list_component.condition_group_description(group)).to eq(expected_text)
        end
      end
    end

    describe "#answer_value_text_for_condition2" do
      context "when answer value is present" do
        let(:condition) { build(:condition, answer_value: "Option 1") }

        it "returns correct text" do
          expected_text = "‘#{condition.answer_value}’"
          expect(page_list_component.answer_value_text_for_condition2(condition)).to eq(expected_text)
        end
      end

      context "when answer value is 'none_of_the_above'" do
        let(:condition) { build(:condition, answer_value: "none_of_the_above") }

        it "returns correct text" do
          expected_text = "‘None of the above’"
          expect(page_list_component.answer_value_text_for_condition2(condition)).to eq(expected_text)
        end
      end

      context "when answer value is missing" do
        let(:condition) { build(:condition, answer_value: nil) }

        it "returns error text" do
          expected_text = "[Answer not selected]"
          expect(page_list_component.answer_value_text_for_condition2(condition)).to eq(expected_text)
        end
      end
    end
  end

  describe "#answer_value_groups" do
    let(:form) { create :form }

    let!(:pages) do
      [
        create(
          :page,
          :with_selection_settings,
          form:,
          selection_options:,
        ),
        create(:page, form:),
        create(:page, form:),
        create(:page, form:),
      ]
    end

    let(:selection_options) do
      [
        { value: "Option 1" },
        { value: "Option 2" },
        { value: "Option 3" },
        { value: "Option 4" },
        { value: "Option 5" },
      ]
    end

    let(:conditions) do
      [
        create(:condition, routing_page_id: pages[0].id, answer_value: "Option 1", goto_page_id: pages[2].id),
        create(:condition, routing_page_id: pages[0].id, answer_value: "Option 2", goto_page_id: pages[2].id),
        create(:condition, routing_page_id: pages[0].id, answer_value: "Option 3", goto_page_id: pages[3].id),
        create(:condition, routing_page_id: pages[0].id, answer_value: "Option 4", goto_page_id: nil, skip_to_end: true),
        create(:condition, :with_exit_page, routing_page_id: pages[0].id, answer_value: "Option 5"),
      ]
    end

    let(:page_list_component) { described_class.new(pages: form.reload.pages, form:) }

    before do
      conditions
    end

    it "groups conditions by goto page, skip to end, and exit page" do
      expected = [
        { group_type: :goto_page, conditions: [conditions[0], conditions[1]] },
        { group_type: :goto_page, conditions: [conditions[2]] },
        { group_type: :skip_to_end, conditions: [conditions[3]] },
        { group_type: :exit_page, exit_page_index: 1, conditions: [conditions[4]] },
      ]
      result = page_list_component.answer_value_groups(form.pages.first)
      expect(result).to eq expected
    end

    context "when given a different order of selection options" do
      let(:selection_options) do
        [
          { value: "Option 5" },
          { value: "Option 4" },
          { value: "Option 3" },
          { value: "Option 2" },
          { value: "Option 1" },
        ]
      end

      it "returns the condition groupings based on the selection options order" do
        expected = [
          { group_type: :goto_page, conditions: [conditions[2]] },
          { group_type: :goto_page, conditions: [conditions[1], conditions[0]] },
          { group_type: :skip_to_end, conditions: [conditions[3]] },
          { group_type: :exit_page, exit_page_index: 1, conditions: [conditions[4]] },
        ]

        result = page_list_component.answer_value_groups(form.pages.first)
        expect(result).to eq expected
      end
    end

    context "when page positions are not in ID order" do
      let!(:pages) do
        [
          create(:page, :with_selection_settings, form:, selection_options:, position: 1),
          create(:page, form:, position: 4),
          create(:page, form:, position: 2),
          create(:page, form:, position: 3),
        ]
      end

      it "sorts groups by page position, not page id" do
        expected = [
          { group_type: :goto_page, conditions: [conditions[0], conditions[1]] },
          { group_type: :goto_page, conditions: [conditions[2]] },
          { group_type: :skip_to_end, conditions: [conditions[3]] },
          { group_type: :exit_page, exit_page_index: 1, conditions: [conditions[4]] },
        ]
        result = page_list_component.answer_value_groups(form.pages.first)
        expect(result).to eq expected
      end
    end
  end
end
