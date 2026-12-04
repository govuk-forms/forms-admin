require "rails_helper"

describe Pages::Selection::TypeController, type: :request do
  let(:form) { create :form }
  let(:pages) { create_list :page, 5, form: }
  let(:page) { pages.first }

  let(:only_one_option) { "true" }
  let(:answer_settings) do
    { selection_options: [{ name: "" }, { name: "" }],
      only_one_option: }
  end
  let(:draft_question) do
    create :draft_question,
           answer_type: "selection",
           page_id:,
           user:,
           form_id: form.id,
           is_optional: false,
           answer_settings:
  end
  let(:page_id) { nil }

  let(:user) { standard_user }

  let(:group) { create(:group, organisation: user.organisation) }

  before do
    Membership.create!(group_id: group.id, user:, added_by: user)
    form.update!(group:)
    draft_question
    login_as user
  end

  describe "#new" do
    before do
      get selection_type_new_path(form_id: form.id)
    end

    it "sets an instance variable for selection_type_path" do
      path = assigns(:selection_type_path)
      expect(path).to eq selection_type_create_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/selection/type")
    end

    context "when draft question does not contain a setting for only_one_option" do
      let(:answer_settings) { {} }

      it "returns nil for only_one_option" do
        selection_type_input = assigns(:selection_type_input)
        expect(selection_type_input.only_one_option).to be_nil
      end
    end

    context "when draft question already contains setting for only_one_option" do
      it "returns the existing draft question answer settings" do
        selection_type_input = assigns(:selection_type_input)
        expect(selection_type_input.only_one_option).to eq "true"
      end
    end

    it_behaves_like "an add a new question page that expects a certain answer type", "selection"
  end

  describe "#create" do
    context "when form is valid and ready to store" do
      before do
        post selection_type_create_path form_id: form.id, params: { pages_selection_type_input: { only_one_option: true } }
      end

      it "saves the the info to draft question" do
        selection_type_input = assigns(:selection_type_input)
        draft_question_settings = selection_type_input.draft_question.answer_settings

        expect(draft_question_settings).to include(only_one_option: "true")
      end

      it "redirects the user to the selection options page" do
        expect(response).to redirect_to selection_options_new_path(form.id)
      end

      it_behaves_like "an add a new question page that expects a certain answer type", "selection"
    end

    context "when form is invalid" do
      before do
        post selection_type_create_path form_id: form.id, params: { pages_selection_type_input: { answer_settings: nil } }
      end

      it "renders the type of answer view if there are errors" do
        expect(response).to have_rendered("pages/selection/type")
      end
    end
  end

  describe "#edit" do
    let(:page) { create :page, :with_selection_settings, form: }
    let(:page_id) { page.id }

    before do
      get selection_type_edit_path(form_id: page.form_id, page_id: page.id)
    end

    it "returns the existing draft question answer settings" do
      selection_type_input = assigns(:selection_type_input)
      expect(selection_type_input.only_one_option).to eq "true"
    end

    it "sets an instance variable for selection_type_path" do
      path = assigns(:selection_type_path)
      expect(path).to eq selection_type_update_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/selection/type")
    end

    # This ensures there is backwards compatibility for existing questions as we previously set "only_one_option" to
    # "0" rather than "false"
    context "when draft question has a value of '0' for only_one_option" do
      let(:only_one_option) { "0" }

      it "returns the existing draft question answer settings" do
        selection_type_input = assigns(:selection_type_input)
        expect(selection_type_input.only_one_option).to eq "false"
      end
    end

    it_behaves_like "an edit question page that expects a certain answer type", "selection"
  end

  describe "#update" do
    let(:page) { create :page, form: }
    let(:page_id) { page.id }

    context "when form is valid and ready to update in the DB" do
      before do
        post selection_type_update_path form_id: form.id, page_id: page.id, params: { pages_selection_type_input: { only_one_option: true } }
      end

      it "saves the the info to draft question" do
        selection_type_input = assigns(:selection_type_input)
        draft_question_settings = selection_type_input.draft_question.answer_settings

        expect(draft_question_settings).to include(only_one_option: "true")
      end

      it "redirects the user to the selection options page" do
        expect(response).to redirect_to selection_options_edit_path(form.id)
      end

      it_behaves_like "an edit question page that expects a certain answer type", "selection"
    end

    context "when form is invalid" do
      before do
        post selection_type_update_path form_id: form.id, page_id: page.id, params: { pages_selection_type_input: { answer_settings: nil } }
      end

      it "renders the type of answer view if there are errors" do
        expect(response).to have_rendered("pages/selection/type")
      end
    end
  end
end
