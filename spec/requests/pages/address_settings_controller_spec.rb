require "rails_helper"

RSpec.describe Pages::AddressSettingsController, type: :request do
  let(:form) { create :form }
  let(:pages) { create_list :page, 5, answer_type: "address", form: }
  let(:user) { standard_user }

  let(:draft_question) do
    create :draft_question_for_new_page,
           answer_type: "address",
           user:,
           form_id: form.id,
           answer_settings: {
             input_type: {
               uk_address: true.to_s,
               international_address: false.to_s,
             },
           }
  end

  let(:address_settings_input) { build :address_settings_input, draft_question: }

  let(:group) { create(:group, organisation: user.organisation) }

  before do
    Membership.create!(group_id: group.id, user:, added_by: user)
    form.update!(group:)
    draft_question
    login_as user
  end

  describe "#new" do
    before do
      get address_settings_new_path(form_id: form.id)
    end

    it "sets an instance variable for address_settings_path" do
      path = assigns(:address_settings_path)
      expect(path).to eq address_settings_new_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/address_settings")
    end

    it_behaves_like "an add a new question page that expects a certain answer type", "address"
  end

  describe "#create" do
    context "when form is invalid" do
      before do
        post address_settings_create_path form_id: form.id, params: { pages_address_settings_input: { input_type: nil } }
      end

      it "renders the address settings view if there are errors" do
        expect(response).to have_rendered("pages/address_settings")
      end
    end

    context "when form is valid and ready to store" do
      before do
        post address_settings_create_path form_id: form.id, params: { pages_address_settings_input: { uk_address: address_settings_input.uk_address, international_address: address_settings_input.international_address } }
      end

      let(:address_settings_input) { build :address_settings_input }

      it "saves the input type to draft question" do
        form = assigns(:address_settings_input)
        expect(form.draft_question.answer_settings).to include(input_type: { uk_address: address_settings_input.uk_address, international_address: address_settings_input.international_address })
      end

      it "redirects the user to the edit question page" do
        expect(response).to redirect_to new_question_path(form.id)
      end

      it_behaves_like "an add a new question page that expects a certain answer type", "address"
    end
  end

  describe "#edit" do
    let(:page) { create :page, :with_address_settings, id: 2, form: }
    let(:draft_question) do
      create :draft_question,
             answer_type: "address",
             user:,
             form_id: form.id,
             page_id: page.id,
             answer_settings: {
               input_type: {
                 uk_address: true.to_s,
                 international_address: false.to_s,
               },
             }
    end

    before do
      get address_settings_edit_path(form_id: page.form_id, page_id: page.id)
    end

    it "returns the existing page input type" do
      form = assigns(:address_settings_input)
      expect(form.uk_address).to eq draft_question.answer_settings[:input_type][:uk_address]
      expect(form.international_address).to eq draft_question.answer_settings[:input_type][:international_address]
    end

    it "sets an instance variable for address_settings_path" do
      path = assigns(:address_settings_path)
      expect(path).to eq address_settings_edit_path(form.id)
    end

    it "renders the template" do
      expect(response).to have_rendered("pages/address_settings")
    end

    it_behaves_like "an edit question page that expects a certain answer type", "address"
  end

  describe "#update" do
    let(:page) do
      new_page = create(:page, :with_address_settings, form:)
      new_page.answer_settings = { input_type: { uk_address: "false", international_address: "true" } }
      new_page
    end
    let(:draft_question) do
      create :draft_question,
             answer_type: "address",
             user:,
             form_id: form.id,
             page_id: page.id
    end

    context "when form is valid and ready to update in the DB" do
      let(:input_type) { { uk_address:, international_address: } }
      let(:uk_address) { page.answer_settings.input_type.uk_address }
      let(:international_address) { page.answer_settings.input_type.international_address }

      before do
        post address_settings_update_path(form_id: page.form_id, page_id: page.id), params: { pages_address_settings_input: { uk_address: "true", international_address: "false" } }
      end

      it "saves the params to draft question" do
        form_instance_variable = assigns(:address_settings_input)
        expect(form_instance_variable.uk_address).to eq "true"
        expect(form_instance_variable.international_address).to eq "false"
        expect(form_instance_variable.draft_question.answer_settings).to include(input_type: { uk_address: "true", international_address: "false" })
      end

      it "redirects the user to the edit question page" do
        expect(response).to redirect_to edit_question_path(form.id, page.id)
      end

      it_behaves_like "an edit question page that expects a certain answer type", "address"
    end

    context "when form is invalid" do
      let(:input_type) { nil }

      before do
        post address_settings_update_path(form_id: page.form_id, page_id: page.id), params: { pages_address_settings_input: { input_type: } }
      end

      it "renders the address settings view if there are errors" do
        expect(response).to have_rendered("pages/address_settings")
      end
    end
  end
end
