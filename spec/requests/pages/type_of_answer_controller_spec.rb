require "rails_helper"

RSpec.describe Pages::TypeOfAnswerController, type: :request do
  let(:form) { create :form }
  let(:pages) { create_list :page, 5, form: }
  let(:page) { pages.first }
  let(:type_of_answer_input) { build :type_of_answer_input }

  let(:group) { create(:group, organisation: standard_user.organisation) }

  before do
    Membership.create!(group_id: group.id, user: standard_user, added_by: standard_user)
    form.update!(group:)
    login_as_standard_user
  end

  describe "#new" do
    before do
      get type_of_answer_new_path(form_id: form.id)
    end

    it "sets an instance variable for type_of_answer_path" do
      path = assigns(:type_of_answer_path)
      expect(path).to eq type_of_answer_new_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered(:type_of_answer)
    end

    it "shows the file answer type option" do
      expect(response.body).to include("File")
    end
  end

  describe "#create" do
    context "when form is valid and ready to store", :capture_logging do
      before do
        post type_of_answer_create_path form_id: form.id, params: { pages_type_of_answer_input: { answer_type: type_of_answer_input.answer_type } }
      end

      context "when answer type is not selection" do
        let(:type_of_answer_input) { build :type_of_answer_input, :with_simple_answer_type }

        it "saves the answer type & answer settings to draft question" do
          expect(type_of_answer_input.draft_question.answer_type).to eq(type_of_answer_input.answer_type)
          expect(type_of_answer_input.draft_question.answer_settings).to be_empty
        end

        it "redirects the user to the question details page" do
          expect(response).to redirect_to new_question_path(form.id)
        end

        it "logs the answer type" do
          expect(log_line["params"]["pages_type_of_answer_input"]["answer_type"]).to eq(type_of_answer_input.answer_type)
          expect(log_line["answer_type"]).to eq(type_of_answer_input.answer_type)
        end
      end

      context "when answer type is selection" do
        let(:type_of_answer_input) { build :type_of_answer_input, answer_type: "selection" }

        it "saves the answer type & answer settings to draft question" do
          form = assigns(:type_of_answer_input)
          expect(form.draft_question.answer_type).to eq(type_of_answer_input.answer_type)
          expect(form.draft_question.answer_settings).to eq(selection_options: [{ name: "" },
                                                                                { name: "" }])
        end

        it "redirects the user to the question text page" do
          expect(response).to redirect_to question_text_new_path(form.id)
        end
      end

      context "when answer type is text" do
        let(:type_of_answer_input) { build :type_of_answer_input, answer_type: "text" }

        it "saves the answer type to draft question" do
          form = assigns(:type_of_answer_input)
          expect(form.draft_question.answer_type).to eq(type_of_answer_input.answer_type)
          expect(form.draft_question.answer_settings).to eq(input_type: nil)
        end

        it "redirects the user to the text settings page" do
          expect(response).to redirect_to text_settings_new_path(form.id)
        end
      end

      context "when answer type is date" do
        let(:type_of_answer_input) { build :type_of_answer_input, answer_type: "date" }

        it "saves the answer type to draft question" do
          form = assigns(:type_of_answer_input)
          expect(form.draft_question.answer_settings).to include(input_type: nil)
        end

        it "redirects the user to the date settings page" do
          expect(response).to redirect_to date_settings_new_path(form.id)
        end
      end

      context "when answer type is address" do
        let(:type_of_answer_input) { build :type_of_answer_input, answer_type: "address" }

        it "saves the answer type to draft question" do
          form = assigns(:type_of_answer_input)
          expect(form.draft_question.answer_type).to eq(type_of_answer_input.answer_type)
          expect(form.draft_question.answer_settings).to eq(input_type: nil)
        end

        it "redirects the user to the address settings page" do
          expect(response).to redirect_to address_settings_new_path(form.id)
        end
      end

      context "when answer type is name" do
        let(:type_of_answer_input) { build :type_of_answer_input, answer_type: "name" }

        it "saves the answer type to draft question" do
          form = assigns(:type_of_answer_input)
          expect(form.draft_question.answer_type).to eq(type_of_answer_input.answer_type)
          expect(form.draft_question.answer_settings).to eq(input_type: nil, title_needed: nil)
        end

        it "redirects the user to the name settings page" do
          expect(response).to redirect_to name_settings_new_path(form.id)
        end
      end
    end

    context "when form is invalid" do
      before do
        post type_of_answer_create_path form_id: form.id, params: { pages_type_of_answer_input: { answer_type: nil } }
      end

      it "renders the type of answer view if there are errors" do
        expect(response).to have_rendered(:type_of_answer)
      end
    end
  end

  describe "#edit", :capture_logging do
    let(:page) { create :page, :with_simple_answer_type, form: }

    before do
      get type_of_answer_edit_path(form_id: page.form_id, page_id: page.id)
    end

    it "returns the existing page answer type" do
      form = assigns(:type_of_answer_input)
      expect(form.answer_type).to eq page.answer_type
    end

    it "sets an instance variable for type_of_answer_path" do
      path = assigns(:type_of_answer_path)
      expect(path).to eq type_of_answer_edit_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered(:type_of_answer)
    end

    it "logs the existing answer type" do
      expect(log_line["answer_type"]).to eq(page.answer_type)
    end

    it "shows the file answer type option" do
      expect(response.body).to include("File")
    end
  end

  describe "#update" do
    let(:page) { create :page, :with_simple_answer_type, form:, answer_type: "email" }

    context "when form is valid and ready to update in the DB", :capture_logging do
      let(:answer_type) { "number" }
      let(:pages_type_of_answer_input) { { answer_type: } }

      before do
        post type_of_answer_update_path(form_id: page.form_id, page_id: page.id), params: { pages_type_of_answer_input: }
      end

      it "saves the updated answer type to draft_question" do
        form = assigns(:type_of_answer_input)
        expect(form.draft_question.answer_type).to eq answer_type
      end

      it "redirects the user to the question details page" do
        expect(response).to redirect_to edit_question_path(form.id, page.id)
      end

      it "logs the updated answer type" do
        expect(log_line["params"]["pages_type_of_answer_input"]["answer_type"]).to eq(answer_type)
        expect(log_line["answer_type"]).to eq(answer_type)
      end

      context "when answer type is selection" do
        let(:answer_type) { "selection" }

        it "saves the answer type to draft_question" do
          form = assigns(:type_of_answer_input)
          expect(form.draft_question.answer_type).to eq "selection"
        end

        it "redirects the user to the selection type page" do
          expect(response).to redirect_to selection_type_edit_path(form.id, page.id)
        end
      end
    end

    context "when form is invalid" do
      before do
        post type_of_answer_create_path form_id: form.id, params: { pages_type_of_answer_input: { answer_type: nil } }
      end

      it "renders the type of answer view if there are errors" do
        expect(response).to have_rendered(:type_of_answer)
      end
    end
  end
end
