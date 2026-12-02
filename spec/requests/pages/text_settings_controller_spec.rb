require "rails_helper"

RSpec.describe Pages::TextSettingsController, type: :request do
  let(:form) { create :form }
  let(:pages) { create_list :page, 5, form: }
  let(:page) { pages.first }
  let(:user) { standard_user }

  let(:text_settings_input) { build :text_settings_input }

  let(:group) { create(:group, organisation: user.organisation) }

  let(:draft_question) do
    create :draft_question,
           answer_type: "text",
           user:,
           form_id: form.id,
           page_id: page_id
  end
  let(:page_id) { nil }

  before do
    Membership.create!(group_id: group.id, user:, added_by: user)
    form.update!(group:)
    draft_question
    login_as user
  end

  describe "#new" do
    before do
      get text_settings_new_path(form_id: form.id)
    end

    it "sets an instance variable for text_settings_path" do
      path = assigns(:text_settings_path)
      expect(path).to eq text_settings_new_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/text_settings")
    end

    it_behaves_like "an add a new question page that expects a certain answer type", "text"
  end

  describe "#create" do
    context "when form is invalid" do
      before do
        post text_settings_create_path form_id: form.id, params: { pages_text_settings_input: { input_type: nil } }
      end

      it "renders the text settings view if there are errors" do
        expect(response).to have_rendered("pages/text_settings")
      end
    end

    context "when form is valid and ready to store" do
      before do
        post text_settings_create_path form_id: form.id, params: { pages_text_settings_input: { input_type: text_settings_input.input_type } }
      end

      let(:text_settings_input) { build :text_settings_input }

      it "saves the input type to draft question answers setting" do
        form = assigns(:text_settings_input)
        expect(form.draft_question.answer_settings).to include(input_type: text_settings_input.input_type)
      end

      it "redirects the user to the edit question page" do
        expect(response).to redirect_to new_question_path(form.id)
      end

      it_behaves_like "an add a new question page that expects a certain answer type", "text"
    end
  end

  describe "#edit" do
    let(:page) { create :page, :with_text_settings, form: }
    let(:draft_question) do
      create :draft_question,
             answer_type: "text",
             user:,
             form_id: form.id,
             page_id: page.id,
             answer_settings: {
               input_type: "single_line",
             }
    end

    before do
      get text_settings_edit_path(form_id: page.form_id, page_id: page.id)
    end

    it "returns the existing page input type" do
      form = assigns(:text_settings_input)
      expect(form.input_type).to eq draft_question.answer_settings[:input_type]
    end

    it "sets an instance variable for text_settings_path" do
      path = assigns(:text_settings_path)
      expect(path).to eq text_settings_edit_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/text_settings")
    end

    it_behaves_like "an edit question page that expects a certain answer type", "text"
  end

  describe "#update" do
    let(:page) { create :page, :with_text_settings, form: }

    context "when form is valid and ready to update in the DB" do
      let(:input_type) { "single_line" }

      before do
        post text_settings_update_path(form_id: page.form_id, page_id: page.id), params: { pages_text_settings_input: { input_type: } }
      end

      it "saves the updated input type to DB" do
        form_instance_variable = assigns(:text_settings_input)
        expect(form_instance_variable.input_type).to eq input_type
        expect(form_instance_variable.draft_question.answer_settings)
          .to include({ input_type: })
      end

      it "redirects the user to the edit question page" do
        expect(response).to redirect_to edit_question_path(form.id, page.id)
      end

      it_behaves_like "an edit question page that expects a certain answer type", "text"
    end

    context "when form is invalid" do
      let(:input_type) { nil }

      before do
        post text_settings_update_path(form_id: page.form_id, page_id: page.id), params: { pages_text_settings_input: { input_type: } }
      end

      it "renders the text settings view if there are errors" do
        expect(response).to have_rendered("pages/text_settings")
      end
    end
  end
end
