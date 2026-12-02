require "rails_helper"

describe Pages::Selection::OptionsController, type: :request do
  let(:form) { create :form }
  let(:pages) { build_list :page, 5, form_id: form.id }
  let(:page) { pages.first }

  let(:user) { standard_user }

  let(:draft_question) do
    create :draft_question,
           answer_type: "selection",
           page_id:,
           user:,
           form_id: form.id,
           is_optional: false,
           answer_settings: { selection_options: [{ name: "", value: "" }, { name: "", value: "" }],
                              only_one_option: false }
  end
  let(:page_id) { nil }

  let(:group) { create(:group, organisation: user.organisation) }

  before do
    Membership.create!(group_id: group.id, user:, added_by: user)
    form.update!(group:)
    draft_question
    login_as user
  end

  describe "#new" do
    before do
      get selection_options_new_path(form_id: form.id)
    end

    it "sets an instance variable for selection_options_path" do
      path = assigns(:selection_options_path)
      expect(path).to eq selection_options_new_path(form.id)
    end

    it "sets an instance variable for bulk_options_url" do
      path = assigns(:bulk_options_url)
      expect(path).to eq selection_bulk_options_new_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/selection/options")
    end

    context "when draft question already contains selection settings" do
      let(:draft_question) do
        create :draft_question,
               answer_type: "selection",
               page_id:,
               user:,
               form_id: form.id,
               is_optional: true,
               answer_settings: { selection_options: [{ name: "Option 1" }, { name: "Option 2" }],
                                  only_one_option: false }
      end

      it "returns the existing draft question answer settings" do
        selection_options_input = assigns(:selection_options_input)
        draft_question_settings = draft_question.answer_settings
        expect(selection_options_input.selection_options.map { |option| { name: option[:name] } }).to eq(draft_question_settings[:selection_options].map { |option| { name: option[:name] } })
        expect(selection_options_input.include_none_of_the_above).to eq "yes"
      end
    end

    it_behaves_like "an add a new question page that expects a certain answer type", "selection"
  end

  describe "#create" do
    context "when form is valid and ready to store", :capture_logging do
      let(:include_none_of_the_above) { "yes" }
      let(:pages_selection_options_input) do
        {
          selection_options: { "0": { name: "Option 1" }, "1": { name: "Option 2" } },
          include_none_of_the_above:,
        }
      end

      before do
        post selection_options_create_path form_id: form.id, params: { pages_selection_options_input: }
      end

      it "logs the selection options" do
        expect(log_line).to include(
          "params" => a_hash_including(
            "pages_selection_options_input" => {
              "selection_options" => { "0" => { "name" => "Option 1" }, "1" => { "name" => "Option 2" } },
              "include_none_of_the_above" => "yes",
            },
          ),
        )
      end

      context "when include_none_of_the_above is yes" do
        it "saves the selection options to the draft question" do
          selection_options_input = assigns(:selection_options_input)
          draft_question_settings = selection_options_input.draft_question.answer_settings

          expect(draft_question_settings).to include(selection_options: [{ name: "Option 1", value: "Option 1" }, { name: "Option 2", value: "Option 2" }])
        end

        it "does not overwrite the only_one_option setting on the draft question" do
          selection_options_input = assigns(:selection_options_input)
          draft_question_settings = selection_options_input.draft_question.answer_settings

          expect(draft_question_settings).to include(only_one_option: false)
        end

        it "updates is_optional on the draft question" do
          selection_options_input = assigns(:selection_options_input)

          expect(selection_options_input.draft_question.is_optional).to be true
        end

        it "redirects the user to the question details page" do
          expect(response).to redirect_to new_question_path(form.id)
        end
      end

      context "when include_none_of_the_above is yes_with_question" do
        let(:include_none_of_the_above) { "yes_with_question" }

        it "redirects the user to the none of the above description page" do
          expect(response).to redirect_to selection_none_of_the_above_new_path(form.id)
        end
      end

      it_behaves_like "an add a new question page that expects a certain answer type", "selection"
    end

    context "when form is invalid" do
      before do
        post selection_options_create_path form_id: form.id, params: { pages_selection_options_input: { answer_settings: nil } }
      end

      it "renders the type of answer view if there are errors" do
        expect(response).to have_rendered("pages/selection/options")
      end
    end
  end

  describe "#edit" do
    let(:page) { create :page, :with_selection_settings, form: }
    let(:page_id) { page.id }

    before do
      get selection_options_edit_path(form_id: page.form_id, page_id: page.id)
    end

    it "returns the existing draft question answer settings" do
      selection_options_input = assigns(:selection_options_input)
      draft_question_settings = draft_question.answer_settings
      expect(selection_options_input.selection_options.map { |option| { name: option[:name] } }).to eq(draft_question_settings[:selection_options].map { |option| { name: option[:name] } })
      expect(selection_options_input.include_none_of_the_above).to eq "no"
    end

    it "sets an instance variable for selections_settings_path" do
      path = assigns(:selection_options_path)
      expect(path).to eq selection_options_edit_path(form.id)
    end

    it "sets an instance variable for bulk_options_url" do
      path = assigns(:bulk_options_url)
      expect(path).to eq selection_bulk_options_edit_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/selection/options")
    end

    it_behaves_like "an edit question page that expects a certain answer type", "selection"
  end

  describe "#update" do
    let(:page) { create :page, form: }
    let(:page_id) { page.id }

    context "when form is valid and ready to update in the DB" do
      let(:include_none_of_the_above) { "yes" }
      let(:pages_selection_options_input) do
        {
          selection_options: { "0": { name: "Option 1" }, "1": { name: "Option 2" } },
          include_none_of_the_above:,
        }
      end

      before do
        post selection_options_update_path(form_id: page.form_id, page_id: page.id),
             params: { pages_selection_options_input: }
      end

      context "when include_none_of_the_above is yes" do
        it "saves the selection options to the draft question" do
          selection_options_input = assigns(:selection_options_input)
          draft_question_settings = selection_options_input.draft_question.answer_settings

          expect(draft_question_settings).to include(selection_options: [{ name: "Option 1", value: "Option 1" }, { name: "Option 2", value: "Option 2" }])
        end

        it "does not overwrite the only_one_option setting on the draft question" do
          selection_options_input = assigns(:selection_options_input)
          draft_question_settings = selection_options_input.draft_question.answer_settings

          expect(draft_question_settings).to include(only_one_option: false)
        end

        it "updates is_optional on the draft question" do
          selection_options_input = assigns(:selection_options_input)

          expect(selection_options_input.draft_question.is_optional).to be true
        end

        it "redirects the user to the question details page" do
          expect(response).to redirect_to edit_question_path(form.id, page.id)
        end
      end

      context "when include_none_of_the_above is yes_with_question" do
        let(:include_none_of_the_above) { "yes_with_question" }

        it "redirects the user to the none of the above description page" do
          expect(response).to redirect_to selection_none_of_the_above_edit_path(form.id, page.id)
        end
      end

      it_behaves_like "an edit question page that expects a certain answer type", "selection"
    end

    context "when form is invalid" do
      before do
        post selection_options_update_path form_id: form.id, page_id: page.id, params: { pages_selection_options_input: { answer_settings: nil } }
      end

      it "renders the selection options view if there are errors" do
        expect(response).to have_rendered("pages/selection/options")
      end
    end
  end
end
