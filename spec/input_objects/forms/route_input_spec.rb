require "rails_helper"

RSpec.describe Forms::RouteInput, type: :model do
  subject(:route_input) { described_class.new(attributes) }

  let(:check_your_answers_value) { GotoValue::EndOfFormValue.new }
  let(:default_value) { GotoValue::DefaultValue.new }

  let(:page) do
    build_stubbed(
      :page,
      :with_selection_settings,
      position: 1,
      selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
    )
  end

  let(:goto_page) { build_stubbed(:page, position: 2) }
  let(:answer_value) { "Yes" }

  let(:attributes) do
    {
      id: 1,
      page_id: page.id,
      goto: "page_#{goto_page.id}",
      answer_value:,
      page: page,
      goto_page: goto_page,
    }
  end

  it "has a valid factory" do
    expect(build(:route_input)).to be_valid
  end

  describe "attributes" do
    it "can be initialized with a hash of attributes" do
      expect(route_input.id).to eq(1)
      expect(route_input.page_id).to eq(page.id)
      expect(route_input.goto).to eq(GotoValue::Page.new(goto_page.id))
      expect(route_input.answer_value).to eq("Yes")
      expect(route_input.page).to eq(page)
    end
  end

  describe "#goes_to_default_next_page?" do
    context "when goto is the default value symbol" do
      it "returns true" do
        route_input.goto = default_value
        expect(route_input.goes_to_default_next_page?).to be true
      end
    end

    context "when goto is the default value string" do
      it "returns true" do
        route_input.goto = default_value.to_s
        expect(route_input.goes_to_default_next_page?).to be true
      end
    end

    context "when goto is some other value" do
      it "returns false" do
        route_input.goto = "page_123"
        expect(route_input.goes_to_default_next_page?).to be false
      end
    end
  end

  describe "#goes_to_end_of_form?" do
    context "when goto is the check_your_answers symbol" do
      it "returns true" do
        route_input.goto = check_your_answers_value
        expect(route_input.goes_to_end_of_form?).to be true
      end
    end

    context "when goto is the check_your_answers string" do
      it "returns true" do
        route_input.goto = check_your_answers_value.to_s
        expect(route_input.goes_to_end_of_form?).to be true
      end
    end

    context "when goto is some other value" do
      it "returns false" do
        route_input.goto = "page_456"
        expect(route_input.goes_to_end_of_form?).to be false
      end
    end
  end

  describe "#goes_to_exit?" do
    context "when goto is an exit page" do
      it "returns true" do
        route_input.goto = "exit_page_123"
        expect(route_input.goes_to_exit?).to be true
      end
    end

    context "when goto is not an exit page" do
      it "returns false" do
        route_input.goto = "page_123"
        expect(route_input.goes_to_exit?).to be false
      end
    end
  end

  describe "#condition_attributes" do
    it "returns nil if the route is to the default next page" do
      route_input.goto = default_value
      expect(route_input.condition_attributes).to be_nil
    end

    it "returns skip_to_end: true if the route is to the end of the form" do
      route_input.goto = check_your_answers_value
      expect(route_input.condition_attributes).to eq({ goto_page_id: nil, skip_to_end: true, check_page_id: page.id, exit_page_id: nil, exit_page_heading: nil, exit_page_markdown: nil })
    end

    it "returns the correct attributes if the route is to a different page" do
      route_input.goto = GotoValue::Page.new(123)
      expect(route_input.condition_attributes).to eq(
        { goto_page_id: 123, skip_to_end: false, check_page_id: page.id, exit_page_id: nil, exit_page_heading: nil, exit_page_markdown: nil },
      )
    end

    it "returns attributes for an exit page" do
      route_input.goto = GotoValue::ExitPage.new(999)
      expect(route_input.condition_attributes).to eq(
        { goto_page_id: nil, skip_to_end: false, check_page_id: page.id, exit_page_id: 999 },
      )
    end
  end

  describe "#label_text" do
    context "when the route is for a generic page" do
      let(:middle_page) { build_stubbed(:page, position: 2) }
      let(:goto_page) { build_stubbed(:page, position: 3) }
      let(:answer_value) { nil }

      it "sets the label correctly for a generic page" do
        expect(route_input.label_text).to eq("After question 1, go to:")
      end
    end

    context "when the route is for a selection page" do
      let(:page) { build_stubbed(:page, :with_selection_settings, position: 1) }
      let(:goto_page) { build_stubbed(:page, position: 2) }
      let(:answer_value) { "Option 1" }

      it "sets the label correctly for a selection page" do
        expect(route_input.label_text).to eq("If option 1 (Option 1), go to:")
      end
    end

    context "when the route is for a selection page with a none of the above option" do
      let(:page) { build_stubbed(:page, :with_selection_settings, position: 1) }
      let(:goto_page) { build_stubbed(:page, position: 2) }
      let(:answer_value) { Condition::NONE_OF_THE_ABOVE }

      it "sets the label correctly for a selection page with a none of the above option" do
        expect(route_input.label_text).to eq("If option 3 (None of the above), go to:")
      end
    end
  end

  describe "#answer_value_is_in_options" do
    let(:page) do
      create(
        :page,
        :with_selection_settings,
        position: 1,
        selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
      )
    end

    context "when answer_value is in answer_options" do
      it "is valid" do
        route_input.page = page
        route_input.answer_value = "Yes"
        expect(route_input).to be_valid
      end
    end

    context "when answer_value is not in answer_options" do
      it "adds an inclusion error" do
        route_input.page = page
        route_input.answer_value = "Maybe"
        expect(route_input).to be_invalid
        expect(route_input.errors[:answer_value]).to include(
          I18n.t("activemodel.errors.models.forms/route_input.attributes.answer_value.inclusion"),
        )
      end
    end

    context "when answer_value is blank" do
      it "does not add an inclusion error" do
        route_input.page = page
        route_input.answer_value = nil
        route_input.valid?
        expect(route_input.errors.where(:answer_value, :inclusion)).to be_empty
      end
    end

    context "when page is nil" do
      it "does not add an inclusion error" do
        route_input.page = nil
        route_input.goto_page = nil
        route_input.answer_value = "Some value"
        route_input.valid?
        expect(route_input.errors.where(:answer_value, :inclusion)).to be_empty
      end
    end

    context "when page is optional and answer_value is none_of_the_above" do
      let(:page) do
        create(
          :page,
          :with_selection_settings,
          position: 1,
          selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
          is_optional: true,
        )
      end

      it "is valid" do
        route_input.page = page
        route_input.answer_value = Condition::NONE_OF_THE_ABOVE
        expect(route_input).to be_valid
      end
    end

    context "when the route has a persisted condition with unchanged answer_value" do
      let(:test_page) do
        create(
          :page,
          :with_selection_settings,
          position: 1,
          selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
        )
      end

      let(:test_goto_page) { create(:page, position: 2) }

      let(:persisted_condition) do
        create(:condition, routing_page: test_page, check_page: test_page, answer_value: "Yes", goto_page_id: test_goto_page.id)
      end

      let(:test_route_input) do
        described_class.new(
          id: persisted_condition.id,
          page_id: test_page.id,
          goto: "page_#{test_goto_page.id}",
          answer_value: "Yes",
          page: test_page,
          goto_page: test_goto_page,
        )
      end

      it "skips the inclusion validation and is valid" do
        expect(test_route_input).to be_valid
        expect(test_route_input.errors.where(:answer_value, :inclusion)).to be_empty
      end
    end

    context "when the route has a persisted condition with changed answer_value" do
      let(:test_page) do
        create(
          :page,
          :with_selection_settings,
          position: 1,
          selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
        )
      end

      let(:test_goto_page) { create(:page, position: 2) }

      let(:persisted_condition) do
        create(:condition, routing_page: test_page, check_page: test_page, answer_value: "Yes", goto_page_id: test_goto_page.id)
      end

      let(:test_route_input) do
        described_class.new(
          id: persisted_condition.id,
          page_id: test_page.id,
          goto: "page_#{test_goto_page.id}",
          answer_value: "No",
          page: test_page,
          goto_page: test_goto_page,
        )
      end

      it "validates the new answer_value and is valid if it's available" do
        # "No" is available because there's only a route for "Yes"
        expect(test_route_input).to be_valid
      end
    end
  end

  describe "#route_is_not_backwards" do
    context "when the route is not backwards" do
      let(:page) do
        build_stubbed(
          :page,
          :with_selection_settings,
          position: 1,
          selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
        )
      end
      let(:goto_page) { build_stubbed(:page, position: 2) }

      it "does not add an error" do
        expect(route_input).to be_valid
      end
    end

    context "when the route is backwards" do
      let(:page) { build_stubbed(:page, position: 2) }
      let(:goto_page) { build_stubbed(:page, position: 1) }
      let(:answer_value) { nil }

      it "adds the correct error" do
        expect(route_input).to be_invalid
        expect(route_input.errors[:goto]).to eq(["The route from question 2 cannot go to a previous question - edit this route"])
      end

      context "when the route is for a selection question" do
        let(:page) { build_stubbed(:page, :with_selection_settings, position: 2) }
        let(:answer_value) { "Option 1" }

        it "adds the correct error" do
          expect(route_input).to be_invalid
          expect(route_input.errors[:goto]).to eq(["The route from question 2, option 1 cannot go to a previous question - edit this route"])
        end
      end

      it "doesn't add an error for a default route" do
        route_input.goto = default_value
        expect(route_input).to be_valid
      end

      it "doesn't add an error for an end of form route" do
        route_input.goto = check_your_answers_value
        expect(route_input).to be_valid
      end

      it "doesn't add an error when not goto_page is set" do
        route_input.goto_page = nil
        expect(route_input).to be_valid
      end
    end
  end

  describe "#answer_options" do
    let(:page) do
      create(
        :page,
        :with_selection_settings,
        position: 1,
        selection_options: [{ name: "Option 1", value: "Option 1" }, { name: "Option 2", value: "Option 2" }],
      )
    end

    it "returns all selection options when there are no existing routes" do
      options = route_input.answer_options

      expect(options.map(&:value)).to eq(["Option 1", "Option 2"])
    end

    context "when there are already options with routing" do
      before do
        create(:condition, routing_page: page, check_page: page, answer_value: "Option 1", goto_page_id: goto_page.id)
        page.reload
      end

      it "excludes options that already have routing" do
        options = route_input.answer_options

        expect(options.map(&:value)).to eq(["Option 2"])
      end
    end

    context "when the page is optional" do
      let(:page) do
        create(
          :page,
          :with_selection_settings,
          position: 1,
          selection_options: [{ name: "Option 1", value: "Option 1" }, { name: "Option 2", value: "Option 2" }],
          is_optional: true,
        )
      end

      it "includes 'None of the above'" do
        options = route_input.answer_options

        expect(options.last.value).to eq(Condition::NONE_OF_THE_ABOVE)
        expect(options.last.label).to eq(I18n.t("page_conditions.none_of_the_above"))
      end

      it "excludes 'None of the above' when it already has a route" do
        create(:condition, routing_page: page, check_page: page, answer_value: Condition::NONE_OF_THE_ABOVE, goto_page_id: goto_page.id)
        page.reload

        options = route_input.answer_options

        expect(options.map(&:value)).not_to include(Condition::NONE_OF_THE_ABOVE)
      end
    end
  end

  describe "validations" do
    describe "presence validations" do
      context "when validate_presence is true" do
        before do
          route_input.validate_presence = true
        end

        context "when answer_value is blank" do
          it "is invalid" do
            route_input.answer_value = nil
            expect(route_input).to be_invalid
            expect(route_input.errors[:answer_value]).to include(I18n.t("activemodel.errors.models.forms/route_input.attributes.answer_value.blank"))
          end
        end

        context "when goto is blank" do
          it "is invalid" do
            route_input.goto = nil
            expect(route_input).to be_invalid
            expect(route_input.errors[:goto]).to include(I18n.t("activemodel.errors.models.forms/route_input.attributes.goto.blank"))
          end
        end

        context "when answer_value and goto are present" do
          it "is valid" do
            route_input.answer_value = "Yes"
            route_input.goto = "page_#{goto_page.id}"
            expect(route_input).to be_valid
          end
        end
      end

      context "when validate_presence is false" do
        before do
          route_input.validate_presence = false
        end

        context "when answer_value is blank" do
          it "is valid" do
            route_input.answer_value = nil
            expect(route_input).to be_valid
          end
        end

        context "when goto_page is blank" do
          it "is valid" do
            route_input.goto = nil
            expect(route_input).to be_valid
          end
        end

        context "when answer_value and goto_page are present" do
          it "is valid" do
            route_input.answer_value = "Yes"
            route_input.goto = "page_#{goto_page.id}"
            expect(route_input).to be_valid
          end
        end
      end
    end

    describe "inclusion validations" do
      describe "#answer_value" do
        let(:page) do
          create(
            :page,
            :with_selection_settings,
            position: 1,
            selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
          )
        end

        context "when answer_value is in answer_options" do
          it "is valid" do
            route_input.page = page
            route_input.answer_value = "Yes"
            expect(route_input).to be_valid
          end
        end

        context "when answer_value is not in answer_options" do
          it "adds an inclusion error" do
            route_input.page = page
            route_input.answer_value = "Maybe"
            expect(route_input).to be_invalid
            expect(route_input.errors[:answer_value]).to include(
              I18n.t("activemodel.errors.models.forms/route_input.attributes.answer_value.inclusion"),
            )
          end
        end

        context "when answer_value is blank" do
          it "does not add an inclusion error" do
            route_input.page = page
            route_input.answer_value = nil
            route_input.valid?
            expect(route_input.errors.where(:answer_value, :inclusion)).to be_empty
          end
        end

        context "when page is nil" do
          it "does not add an inclusion error" do
            route_input.page = nil
            route_input.goto_page = nil
            route_input.answer_value = "Some value"
            route_input.valid?
            expect(route_input.errors.where(:answer_value, :inclusion)).to be_empty
          end
        end

        context "when page is optional and answer_value is none_of_the_above" do
          let(:page) do
            create(
              :page,
              :with_selection_settings,
              position: 1,
              selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
              is_optional: true,
            )
          end

          it "is valid" do
            route_input.page = page
            route_input.answer_value = Condition::NONE_OF_THE_ABOVE
            expect(route_input).to be_valid
          end
        end

        context "when the route has a persisted condition with unchanged answer_value" do
          let(:test_page) do
            create(
              :page,
              :with_selection_settings,
              position: 1,
              selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
            )
          end

          let(:test_goto_page) { create(:page, position: 2) }

          let(:persisted_condition) do
            create(:condition, routing_page: test_page, check_page: test_page, answer_value: "Yes", goto_page_id: test_goto_page.id)
          end

          let(:test_route_input) do
            described_class.new(
              id: persisted_condition.id,
              page_id: test_page.id,
              goto: "page_#{test_goto_page.id}",
              answer_value: "Yes",
              page: test_page,
              goto_page: test_goto_page,
            )
          end

          it "skips the inclusion validation and is valid" do
            expect(test_route_input).to be_valid
            expect(test_route_input.errors.where(:answer_value, :inclusion)).to be_empty
          end
        end

        context "when the route has a persisted condition with changed answer_value" do
          let(:test_page) do
            create(
              :page,
              :with_selection_settings,
              position: 1,
              selection_options: [{ name: "Yes", value: "Yes" }, { name: "No", value: "No" }],
            )
          end

          let(:test_goto_page) { create(:page, position: 2) }

          let(:persisted_condition) do
            create(:condition, routing_page: test_page, check_page: test_page, answer_value: "Yes", goto_page_id: test_goto_page.id)
          end

          let(:test_route_input) do
            described_class.new(
              id: persisted_condition.id,
              page_id: test_page.id,
              goto: "page_#{test_goto_page.id}",
              answer_value: "No",
              page: test_page,
              goto_page: test_goto_page,
            )
          end

          it "validates the new answer_value and is valid if it's available" do
            # "No" is available because there's only a route for "Yes"
            expect(test_route_input).to be_valid
          end
        end
      end

      describe "#goto" do
        let(:valid_goto_value) { GotoValue::Page.new(goto_page.id) }
        let(:goto_options) { [["Question 2", valid_goto_value], ["Check your answers", GotoValue::EndOfFormValue.new]] }

        before { route_input.goto_options = goto_options }

        context "when goto is included in goto_options" do
          it "is valid" do
            route_input.goto = valid_goto_value
            expect(route_input).to be_valid
          end
        end

        context "when goto is not included in goto_options" do
          it "adds a not_in_options error" do
            route_input.goto = GotoValue::Page.new(99_999)
            expect(route_input).to be_invalid
            expect(route_input.errors[:goto]).to include(
              I18n.t("activemodel.errors.models.forms/route_input.attributes.goto.inclusion"),
            )
          end
        end

        context "when goto is blank" do
          it "does not add a not_in_options error" do
            route_input.goto = nil
            route_input.valid?
            expect(route_input.errors.where(:goto, :inclusion)).to be_empty
          end
        end

        context "when goto_options is nil" do
          it "does not add a not_in_options error" do
            route_input.goto_options = nil
            route_input.goto = GotoValue::Page.new(99_999)
            route_input.valid?
            expect(route_input.errors.where(:goto, :inclusion)).to be_empty
          end
        end
      end
    end
  end
end
