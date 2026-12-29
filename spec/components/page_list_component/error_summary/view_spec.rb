require "rails_helper"

RSpec.describe PageListComponent::ErrorSummary::View, type: :component do
  let(:form) { create :form }
  let(:pages) { form.reload.pages }
  let(:error_summary_component) { described_class.new(form) }

  describe "rendering component" do
    context "when there are no pages" do
      it "is blank" do
        render_inline(error_summary_component)

        expect(page).to have_no_css("*")
      end
    end

    context "when there are no conditions with errors" do
      let(:form) { create :form, :ready_for_routing }

      before do
        create :condition, routing_page_id: pages.first.id, check_page_id: pages.first.id, answer_value: "Option 1", goto_page_id: pages.last.id
        pages.first.reload
      end

      it "is blank" do
        render_inline(error_summary_component)

        expect(page).to have_no_css("*")
      end
    end

    context "when the form has a route with an error" do
      let(:form) { create :form, :ready_for_routing }

      before do
        create :condition, routing_page_id: pages.last.id, check_page_id: pages.last.id, answer_value: "Option 1", goto_page_id: pages.first.id
        pages.last.reload
      end

      it "renders the error_summary" do
        render_inline(error_summary_component)

        expect(page).to have_css(".govuk-error-summary")
      end

      it "renders the error link" do
        render_inline(error_summary_component)

        expect(page).to have_link(
          I18n.t("errors.routes.page_list.cannot_route_backwards_from_selection_page", question_number: 5, count: 1),
          href: "##{described_class.page_error_id(pages.last)}",
        )
      end
    end

    context "when the form has multiple routes with errors" do
      let(:form) { create :form, :ready_for_routing }

      before do
        create :condition, routing_page_id: pages.second.id, check_page_id: pages.second.id, answer_value: "Option 1", goto_page_id: pages.first.id
        create :condition, routing_page_id: pages.second.id, check_page_id: pages.second.id, answer_value: "Option 2", goto_page_id: pages.first.id
        create :condition, routing_page_id: pages.third.id, check_page_id: pages.third.id, answer_value: "Option 1", goto_page_id: pages.second.id
        pages.each(&:reload)

        render_inline(error_summary_component)
      end

      it "renders the error_summary" do
        expect(page).to have_css(".govuk-error-summary")
      end

      it "renders both error links" do
        expect(page).to have_link(
          I18n.t("errors.routes.page_list.cannot_route_backwards_from_selection_page", question_number: 2, count: 2),
          href: "##{described_class.page_error_id(pages.second)}",
        )
        expect(page).to have_link(
          I18n.t("errors.routes.page_list.cannot_route_backwards_from_selection_page", question_number: 3, count: 1),
          href: "##{described_class.page_error_id(pages.third)}",
        )
      end
    end

    context "when the form has a branch route" do
      let(:form) { create :form, :ready_for_multiple_branches }

      before do
        create :condition, routing_page_id: pages.first.id, check_page_id: pages.first.id, answer_value: "Option 1", goto_page_id: pages.last.id
        pages.each(&:reload)
      end

      context "and the any other answer route skip to question has been moved to before the skip from question" do
        before do
          create :condition, routing_page_id: pages.second.id, check_page_id: pages.first.id, answer_value: nil, goto_page_id: pages.first.id
          pages.each(&:reload)

          render_inline(error_summary_component)
        end

        it "renders an error message" do
          error_message = I18n.t("errors.routes.page_list.cannot_route_backwards_from_generic_page", question_number: 2)
          expect(page).to have_css ".govuk-error-summary", text: error_message
          expect(page).to have_link error_message, href: "#page-#{pages.second.id}"
        end
      end
    end
  end

  describe "methods" do
    let(:form) { create :form, :ready_for_routing }

    before do
      pages.each(&:reload)
    end

    describe "#errors_for_summary" do
      it "returns an empty array" do
        expect(error_summary_component.errors_for_summary).to eq []
      end

      context "when there is a backward route" do
        let(:expected_page_field_id) { "page-#{form.pages.second.id}" }

        before do
          create :condition, routing_page_id: form.pages.second.id, check_page_id: form.pages.second.id, goto_page_id: form.pages.first.id
          form.pages.second.reload
        end

        it "returns only the backward route error" do
          expect(error_summary_component.errors_for_summary).to eq [
            OpenStruct.new(message: "A route from question 2 is going to a previous question - edit this route", link: "##{expected_page_field_id}"),
          ]
        end
      end
    end

    describe ".generate_error_message" do
      it "returns nil when the page has no errors" do
        expect(described_class.generate_error_message(form.pages.first)).to be_nil
      end

      context "when the page is a generic page with a backward route" do
        before do
          create :condition, routing_page_id: form.pages.second.id, check_page_id: form.pages.second.id, goto_page_id: form.pages.first.id
          form.pages.second.reload
        end

        it "returns the correct error message" do
          expect(described_class.generate_error_message(form.pages.second)).to eq "A route from question 2 is going to a previous question - edit this route"
        end
      end

      context "when the page is a selection page with a single backward route" do
        before do
          form.pages << (create :page, :with_selection_settings, form: form, position: 2)
          create :condition, routing_page_id: form.pages.last.id, check_page_id: form.pages.last.id, goto_page_id: form.pages.first.id, answer_value: "Option 1"
          form.pages.last.reload
        end

        it "returns the correct error message" do
          expect(described_class.generate_error_message(form.pages.last)).to eq "A route from question 2 is going to a previous question - edit this route"
        end
      end

      context "when the page is a selection page with multiple backward routes" do
        before do
          form.pages << (create :page, :with_selection_settings, form: form, position: 2)
          create :condition, routing_page_id: form.pages.last.id, check_page_id: form.pages.last.id, goto_page_id: form.pages.first.id, answer_value: "Option 1"
          create :condition, routing_page_id: form.pages.last.id, check_page_id: form.pages.last.id, goto_page_id: form.pages.first.id, answer_value: "Option 2"
          form.pages.last.reload
        end

        it "returns the correct error message" do
          expect(described_class.generate_error_message(form.pages.last)).to eq "Routes from question 2 are going to a previous question - edit this question’s routes"
        end
      end
    end
  end
end
