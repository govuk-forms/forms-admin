require "rails_helper"

describe Pages::Selection::BulkOptionsController, type: :request do
  let(:form) { create :form }
  let(:pages) { create_list :page, 5, form: }
  let(:page) { pages.first }
  let(:user) { standard_user }

  let(:draft_question) do
    create :draft_question,
           answer_type: "selection",
           page_id:,
           user:,
           form_id: form.id,
           is_optional: false,
           answer_settings: { selection_options: [{ name: "" }, { name: "" }],
                              only_one_option: "true" }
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
      get selection_bulk_options_new_path(form_id: form.id)
    end

    it "sets an instance variable for back_link_url" do
      path = assigns(:back_link_url)
      expect(path).to eq selection_type_new_path(form.id)
    end

    it "sets an instance variable for bulk_options_path" do
      path = assigns(:bulk_options_path)
      expect(path).to eq selection_bulk_options_new_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/selection/bulk_options")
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
                                  only_one_option: "true" }
      end

      it "returns the existing draft question answer settings" do
        settings_form = assigns(:bulk_options_input)
        draft_question_settings = draft_question.answer_settings
        expect(settings_form.bulk_selection_options).to eq(draft_question_settings[:selection_options].map { |option| option[:name] }.join("\n"))
        expect(settings_form.include_none_of_the_above).to eq "yes"
      end
    end

    it_behaves_like "an add a new question page that expects a certain answer type", "selection"
  end

  describe "#create" do
    before do
      post selection_bulk_options_create_path(form_id: form.id, params:)
    end

    context "when form is valid and ready to store" do
      let(:include_none_of_the_above) { "yes" }
      let(:params) do
        {
          pages_selection_bulk_options_input:
            {
              bulk_selection_options: "Option 1\nOption 2",
              include_none_of_the_above:,
            },
        }
      end

      context "when 'include_none_of_the_above' is yes" do
        it "saves the settings to the draft question" do
          settings_form = assigns(:bulk_options_input)
          draft_question_settings = settings_form.draft_question.answer_settings

          expect(draft_question_settings).to include(only_one_option: "true",
                                                     selection_options: [{ name: "Option 1", value: "Option 1" }, { name: "Option 2", value: "Option 2" }])
          expect(settings_form.draft_question.is_optional).to be true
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
      let(:params) do
        {
          pages_selection_bulk_options_input: { bulk_selection_options: "" },
        }
      end

      it "renders the type of answer view if there are errors" do
        expect(response).to have_rendered("pages/selection/bulk_options")
      end
    end
  end

  describe "#edit" do
    let(:page) { create :page, :with_selection_settings, form:, answer_settings: }
    let(:answer_settings) { { selection_options: } }
    let(:selection_options) { [{ name: "Option 1", value: "Option 1" }, { name: "Option 2", value: "Option 2" }] }
    let(:page_id) { page.id }

    before do
      get selection_bulk_options_edit_path(form_id: page.form_id, page_id: page.id)
    end

    it "returns the existing draft question answer settings" do
      settings_form = assigns(:bulk_options_input)
      draft_question_settings = settings_form.draft_question.answer_settings
      expect(settings_form.bulk_selection_options).to eq(draft_question_settings[:selection_options].map { |option| option[:name] }.join("\n"))
      expect(settings_form.include_none_of_the_above).to eq "no"
    end

    it "sets an instance variable for back_link_url" do
      path = assigns(:back_link_url)
      expect(path).to eq edit_question_path(form.id, page.id)
    end

    it "sets an instance variable for bulk_options_path" do
      path = assigns(:bulk_options_path)
      expect(path).to eq selection_bulk_options_edit_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/selection/bulk_options")
    end

    it_behaves_like "an edit question page that expects a certain answer type", "selection"
  end

  describe "#update" do
    let(:page) { create :page, :with_selection_settings, form:, answer_settings: }
    let(:page_id) { page.id }
    let(:answer_settings) { { only_one_option: "true", selection_options: } }
    let(:selection_options) { [{ name: "Old option 1" }, { name: "Old option 2" }] }
    let(:include_none_of_the_above) { "yes" }
    let(:pages_selection_bulk_options_input) do
      {
        bulk_selection_options: "Option 1\nNew option 2",
        include_none_of_the_above:,
      }
    end

    before do
      post(selection_bulk_options_update_path(form_id: page.form_id, page_id: page.id), params:)
    end

    context "when form is valid and ready to update in the DB" do
      let(:params) do
        {
          pages_selection_bulk_options_input:
            {
              bulk_selection_options: "Option 1\nNew option 2",
              include_none_of_the_above:,
            },
        }
      end

      context "when 'include_none_of_the_above' is yes" do
        it "saves the updated answer settings to DB" do
          settings_form = assigns(:bulk_options_input)
          draft_question_settings = settings_form.draft_question.answer_settings

          new_settings = { only_one_option: "true", selection_options: [{ name: "Option 1", value: "Option 1" }, { name: "New option 2", value: "New option 2" }] }
          expect(draft_question_settings).to eq new_settings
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
      let(:params) do
        { pages_selection_bulk_options_input: { bulk_selection_options: nil } }
      end

      it "renders the bulk selection options view if there are errors" do
        expect(response).to have_rendered("pages/selection/bulk_options")
      end
    end
  end
end
