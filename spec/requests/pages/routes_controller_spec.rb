require "rails_helper"

describe Pages::RoutesController, type: :request do
  let(:form) { create :form, :ready_for_routing }
  let(:pages) { form.pages }
  let(:page) do
    pages.first.tap do |first_page|
      first_page.is_optional = false
      first_page.answer_type = "selection"
      first_page.answer_settings = DataStruct.new(
        only_one_option: true,
        selection_options: [OpenStruct.new(attributes: { name: "Option 1" }),
                            OpenStruct.new(attributes: { name: "Option 2" })],
      )
    end
  end

  let(:group) { create(:group, organisation: standard_user.organisation) }
  let(:user) { standard_user }

  before do
    Membership.create!(group_id: group.id, user: standard_user, added_by: standard_user)
    form.update!(group:)
    login_as user
  end

  describe "#new" do
    before do
      get new_route_path(form_id: form.id, page_id: page.id)
    end

    it "renders the new route template" do
      expect(response).to have_http_status(:ok)
      expect(response).to render_template("pages/routes/new")
    end

    it "renders the form with answer_value and goto selects" do
      expect(response.body).to include("select")
      expect(response.body).to include('name="forms_route_input[answer_value]"')
      expect(response.body).to include('name="forms_route_input[goto]"')
    end

    context "when the question is not a selection question with one option" do
      before do
        page.answer_settings.only_one_option = false
        page.save!
        get new_route_path(form_id: form.id, page_id: page.id)
      end

      it "redirects to the routes page" do
        expect(response).to redirect_to(routes_path(form_id: form.id))
      end
    end
  end

  describe "#create" do
    context "with valid params" do
      it "redirects to routes page with success message" do
        post create_route_path(form_id: form.id, page_id: page.id),
             params: { forms_route_input: { answer_value: "Option 1", goto: "page_#{pages.last.id}" } }

        expect(response).to redirect_to(routes_path(form_id: form.id))
        expect(flash[:success]).to eq(I18n.t("banner.success.page.route_saved", question_number: page.position))
      end

      it "creates a condition" do
        expect {
          post create_route_path(form_id: form.id, page_id: page.id),
               params: { forms_route_input: { answer_value: "Option 1", goto: "page_#{pages.last.id}" } }
        }.to change(Condition, :count).by(1)
      end

      it "sets the condition with correct attributes" do
        post create_route_path(form_id: form.id, page_id: page.id),
             params: { forms_route_input: { answer_value: "Option 1", goto: "page_#{pages.last.id}" } }

        condition = Condition.last
        expect(condition.routing_page_id).to eq(page.id)
        expect(condition.check_page_id).to eq(page.id)
        expect(condition.answer_value).to eq("Option 1")
        expect(condition.goto_page_id).to eq(pages.last.id)
      end

      context "when the question is not a selection question with one option" do
        before do
          page.answer_settings.only_one_option = false
          page.save!
          post create_route_path(form_id: form.id, page_id: page.id),
               params: { forms_route_input: { answer_value: "Option 1", goto: "page_#{pages.last.id}" } }
        end

        it "redirects to the routes page" do
          expect(response).to redirect_to(routes_path(form_id: form.id))
        end
      end
    end

    context "with goto as end_of_form" do
      it "sets skip_to_end to true" do
        post create_route_path(form_id: form.id, page_id: page.id),
             params: { forms_route_input: { answer_value: "Option 1", goto: "end_of_form" } }

        condition = Condition.last
        expect(condition.skip_to_end).to be true
        expect(condition.goto_page_id).to be_nil
      end
    end

    context "with goto as an exit page" do
      let!(:exit_page) { create(:exit_page, question_page: page, heading: "Cannot continue", markdown: "You cannot continue") }

      it "sets exit_page_id on the condition" do
        post create_route_path(form_id: form.id, page_id: page.id),
             params: { forms_route_input: { answer_value: "Option 1", goto: "exit_page_#{exit_page.id}" } }

        condition = Condition.last
        expect(condition.exit_page_id).to eq(exit_page.id)
        expect(condition.goto_page_id).to be_nil
        expect(condition.skip_to_end).to be false
      end
    end

    context "with invalid params" do
      it "re-renders new with unprocessable_content status" do
        post create_route_path(form_id: form.id, page_id: page.id),
             params: { forms_route_input: { answer_value: "", goto: "" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response).to render_template("pages/routes/new")
      end

      it "does not create a condition" do
        expect {
          post create_route_path(form_id: form.id, page_id: page.id),
               params: { forms_route_input: { answer_value: "", goto: "" } }
        }.not_to(change(Condition, :count))
      end

      context "with saved routes submitted but unchanged" do
        before do
          create :condition, routing_page_id: page.id, check_page_id: page.id,
                             goto_page_id: pages[1].id, answer_value: "Option 1"
        end

        it "preserves saved routes in the re-render" do
          post create_route_path(form_id: form.id, page_id: page.id),
               params: {
                 forms_route_input: { answer_value: "", goto: "" },
                 existing_routes: { "0" => { page_id: page.id, answer_value: "Option 1", goto: "page_#{pages[1].id}" } },
               }

          expect(response.body).to include('value="Option 1"')
          expect(response.body).to include("select")
        end
      end
    end

    context "when new route is blank but existing routes changed" do
      let!(:existing_condition) do
        create :condition, routing_page_id: page.id, check_page_id: page.id,
                           goto_page_id: pages[1].id, answer_value: "Option 1"
      end

      it "redirects to routes page with success message" do
        post create_route_path(form_id: form.id, page_id: page.id),
             params: {
               forms_route_input: { answer_value: "", goto: "" },
               existing_routes: { "0" => { page_id: page.id, answer_value: "Option 1", goto: "page_#{pages.last.id}" } },
             }

        expect(response).to redirect_to(routes_path(form_id: form.id))
        expect(flash[:success]).to eq(I18n.t("banner.success.page.route_saved", question_number: page.position))
      end

      it "updates the existing condition" do
        post create_route_path(form_id: form.id, page_id: page.id),
             params: {
               forms_route_input: { answer_value: "", goto: "" },
               existing_routes: { "0" => { page_id: page.id, answer_value: "Option 1", goto: "page_#{pages.last.id}" } },
             }

        existing_condition.reload
        expect(existing_condition.goto_page_id).to eq(pages.last.id)
      end

      it "does not create a new condition" do
        expect {
          post create_route_path(form_id: form.id, page_id: page.id),
               params: {
                 forms_route_input: { answer_value: "", goto: "" },
                 existing_routes: { "0" => { page_id: page.id, answer_value: "Option 1", goto: "page_#{pages.last.id}" } },
               }
        }.not_to change(Condition, :count)
      end
    end

    context "when new route is blank and existing routes unchanged" do
      before do
        create :condition, routing_page_id: page.id, check_page_id: page.id,
                           goto_page_id: pages[1].id, answer_value: "Option 1"
      end

      it "re-renders with validation errors" do
        post create_route_path(form_id: form.id, page_id: page.id),
             params: {
               forms_route_input: { answer_value: "", goto: "" },
               existing_routes: { "0" => { page_id: page.id, answer_value: "Option 1", goto: "page_#{pages[1].id}" } },
             }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response).to render_template("pages/routes/new")
      end
    end

    context "when save_and_add_another is pressed" do
      let(:save_and_add_another_params) do
        { forms_route_input: { answer_value: "Option 1", goto: "page_#{pages.last.id}" }, save_and_add_another: "Save and add another route" }
      end

      context "with valid params and more options available" do
        it "re-renders new with ok status" do
          post create_route_path(form_id: form.id, page_id: page.id), params: save_and_add_another_params

          expect(response).to have_http_status(:ok)
          expect(response).to render_template("pages/routes/new")
        end

        it "creates a condition" do
          expect {
            post create_route_path(form_id: form.id, page_id: page.id), params: save_and_add_another_params
          }.to change(Condition, :count).by(1)
        end

        it "shows a success flash" do
          post create_route_path(form_id: form.id, page_id: page.id), params: save_and_add_another_params

          expect(flash[:success]).to eq(I18n.t("banner.success.page.route_saved", question_number: page.position))
        end

        it "excludes the saved option from the new form's answer_value select" do
          post create_route_path(form_id: form.id, page_id: page.id), params: save_and_add_another_params

          # Check that Option 1 is not in the NEW route's answer_value select (but may be in saved routes)
          html = response.body
          new_form_section = html.match(/<h2 class="govuk-heading-s">\s*Add a new route\s*<\/h2>(.*)<\/form>/m)[1]
          expect(new_form_section).not_to include('value="Option 1"')
          expect(new_form_section).to include('value="Option 2"')
        end

        it "includes the saved route in the response" do
          post create_route_path(form_id: form.id, page_id: page.id), params: save_and_add_another_params

          expect(response.body).to include("Option 1")
        end
      end

      context "when all options are now routed" do
        before do
          create :condition, routing_page_id: page.id, check_page_id: page.id,
                             goto_page_id: pages.last.id, answer_value: "Option 1"
        end

        it "redirects to routes page" do
          post create_route_path(form_id: form.id, page_id: page.id),
               params: { forms_route_input: { answer_value: "Option 2", goto: "page_#{pages.last.id}" }, save_and_add_another: "Save and add another route" }

          expect(response).to redirect_to(routes_path(form_id: form.id))
          expect(flash[:success]).to eq(I18n.t("banner.success.page.route_saved", question_number: page.position))
        end
      end

      context "with invalid params" do
        it "re-renders new with unprocessable_content status" do
          post create_route_path(form_id: form.id, page_id: page.id),
               params: { forms_route_input: { answer_value: "", goto: "" }, save_and_add_another: "Save and add another route" }

          expect(response).to have_http_status(:unprocessable_content)
          expect(response).to render_template("pages/routes/new")
        end
      end

      context "with saved routes updated" do
        let!(:existing_condition) do
          create :condition, routing_page_id: page.id, check_page_id: page.id,
                             goto_page_id: pages[1].id, answer_value: "Option 1"
        end

        it "updates saved route destination" do
          post create_route_path(form_id: form.id, page_id: page.id),
               params: {
                 forms_route_input: { answer_value: "Option 2", goto: "page_#{pages.last.id}" },
                 existing_routes: { "0" => { page_id: page.id, answer_value: "Option 1", goto: "page_#{pages.last.id}" } },
               }

          existing_condition.reload
          expect(existing_condition.goto_page_id).to eq(pages.last.id)
        end

        it "destroys condition when saved route changed to default" do
          post create_route_path(form_id: form.id, page_id: page.id),
               params: {
                 forms_route_input: { answer_value: "Option 2", goto: "page_#{pages.last.id}" },
                 existing_routes: { "0" => { page_id: page.id, answer_value: "Option 1", goto: "default" } },
               }

          expect(Condition.exists?(existing_condition.id)).to be false
        end
      end
    end
  end

  describe "#show" do
    before do
      get show_routes_path(form_id: form.id, page_id: page.id)
    end

    it "renders the routing page template" do
      expect(response).to render_template("pages/routes/show")
    end

    context "when the page is at the end of the form" do
      let(:page) do
        pages.last.tap do |last_page|
          last_page.is_optional = false
          last_page.answer_type = "selection"
          last_page.answer_settings = DataStruct.new(
            only_one_option: true,
            selection_options: [OpenStruct.new(attributes: { name: "Option 1" }),
                                OpenStruct.new(attributes: { name: "Option 2" })],
          )
        end
      end

      it "renders the routing page template" do
        expect(response).to render_template("pages/routes/show")
      end
    end
  end

  describe "#delete" do
    before do
      get delete_routes_path(form_id: form.id, page_id: page.id)
    end

    it "renders the delete confirmation for routes template" do
      expect(response).to have_http_status(:ok)
      expect(response).to render_template("pages/routes/delete")
    end
  end

  describe "#destroy" do
    let!(:condition) { create :condition, routing_page_id: page.id, check_page_id: page.id, goto_page_id: pages.last.id, answer_value: "Option 1" }
    let(:secondary_skip_page) { form.pages[2] }
    let!(:secondary_skip) { create :condition, routing_page_id: secondary_skip_page.id, check_page_id: page.id, goto_page_id: pages[3].id }

    context "when confirmed" do
      it "redirects to page list" do
        delete destroy_routes_path(form_id: form.id, page_id: page.id, pages_routes_delete_confirmation_input: { confirm: "yes" })
        expect(response).to redirect_to form_pages_path(form_id: form.id)
      end

      it "destroys the conditions" do
        delete destroy_routes_path(form_id: form.id, page_id: page.id, pages_routes_delete_confirmation_input: { confirm: "yes" })
        expect(Condition.exists?(condition.id)).to be false
        expect(Condition.exists?(secondary_skip.id)).to be false
      end

      context "but one of the routes is already deleted" do
        it "does not render an error page" do
          delete destroy_routes_path(form_id: form.id, page_id: page.id, pages_routes_delete_confirmation_input: { confirm: "yes" })
          expect(response).not_to be_client_error
        end
      end
    end

    context "when given invalid params" do
      it "renders the delete page" do
        delete destroy_routes_path(form_id: form.id, page_id: page.id, pages_routes_delete_confirmation_input: { confirm: nil })

        expect(response).to have_http_status(:unprocessable_content)
        expect(response).to render_template("pages/routes/delete")
      end
    end

    context "when not confirmed" do
      it "redirects to routes page" do
        delete destroy_routes_path(form_id: form.id, page_id: page.id, pages_routes_delete_confirmation_input: { confirm: "no" })
        expect(response).to redirect_to show_routes_path(form_id: form.id, page_id: page.id)
      end

      it "does not destroy the conditions" do
        delete destroy_routes_path(form_id: form.id, page_id: page.id, pages_routes_delete_confirmation_input: { confirm: "no" })
        expect(Condition.exists?(condition.id)).to be true
        expect(Condition.exists?(secondary_skip.id)).to be true
      end
    end
  end
end
