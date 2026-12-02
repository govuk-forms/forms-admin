require "rails_helper"

feature "Editing answer_settings for existing question", type: :feature do
  let(:form) { create :form }
  let(:group) { create(:group, organisation: standard_user.organisation) }
  let(:pages) { form.reload.pages }

  before do
    create(:page, :with_address_settings, form:)
    create(:page, :with_date_settings, form:, input_type: "date_of_birth")
    create(:page, :with_name_settings, form:, input_type: "first_middle_and_last_name", title_needed: "true")
    create(:page, :with_selection_settings, form:, is_optional: true)
    create(:page, :with_text_settings, form:, input_type: "long_text")

    GroupForm.create! group:, form_id: form.id
    create(:membership, group:, user: standard_user, added_by: standard_user)

    login_as standard_user
  end

  context "when a form has existing pages with answer types" do
    scenario "view answer_settings for each answer type and check the values are set" do
      when_i_viewing_an_existing_form
      and_i_view_a_list_of_existing_questions

      pages.each do |question|
        and_i_want_to_edit(question)
        then_i_want_change_answer_settings_for(question)
        and_i_should_see_the_previous_values(question)
        then_go_back_to_list_of_questions
      end
    end
  end

private

  def when_i_viewing_an_existing_form
    visit form_path(form.id)
    expect_page_to_have_no_axe_errors(page)
  end

  def and_i_view_a_list_of_existing_questions
    click_on "Add and edit your questions"
    expect(page.find("h1")).to have_text "Add and edit your questions"
    expect(page).to have_css(".govuk-summary-list__row", count: 5)
    expect_page_to_have_no_axe_errors(page)
  end

  def and_i_want_to_edit(question)
    click_link "Edit", href: edit_question_path(form.id, question.id)
    expect(page.find("h1")).to have_text "Edit question"
    expect(find_field("pages_question_input[question_text]").value).to eq question.question_text
    expect_page_to_have_no_axe_errors(page)
  end

  def then_i_want_change_answer_settings_for(question)
    href = get_change_link_for(question)
    # Some "edit question" pages have multiple links to the same url.
    first(:link, "Change", href:).click
  end

  def get_change_link_for(question)
    case question.answer_type.to_sym
    when :address
      address_settings_edit_path(form_id: form.id, page_id: question.id)
    when :date
      date_settings_edit_path(form_id: form.id, page_id: question.id)
    when :name
      name_settings_edit_path(form_id: form.id, page_id: question.id)
    when :selection
      selection_options_edit_path(form_id: form.id, page_id: question.id)
    when :text
      text_settings_edit_path(form_id: form.id, page_id: question.id)
    end
  end

  def and_i_should_see_the_previous_values(question)
    case question.answer_type.to_sym
    when :address
      check_address_answer_settings
    when :date
      check_date_answer_settings
    when :name
      check_name_answer_settings
    when :selection
      check_selection_answer_settings
    when :text
      check_text_answer_settings
    end
  end

  def then_go_back_to_list_of_questions
    click_on "Back to your questions"
  end

  def check_address_answer_settings
    expect(page.find("h1")).to have_text "What kind of addresses do you expect to receive?"
    expect_page_to_have_no_axe_errors(page)
    expect(page).to have_checked_field("UK addresses", visible: :all)
    expect(page).to have_checked_field("International addresses", visible: :all)
    click_button "Continue"
    expect(page.find(".govuk-summary-list")).to have_text "UK and international addresses"
  end

  def check_date_answer_settings
    expect(page.find("h1")).to have_text "Are you asking for someone’s date of birth?"
    expect_page_to_have_no_axe_errors(page)
    expect(page).to have_checked_field("pages_date_settings_input[input_type]", with: "date_of_birth", visible: :all)
    click_button "Continue"
    expect(page.find_all(".govuk-summary-list__value")[1]).to have_text "Yes"
  end

  def check_name_answer_settings
    expect(page.find("h1")).to have_text "Ask for a person’s name"
    expect_page_to_have_no_axe_errors(page)
    expect(page).to have_checked_field("pages_name_settings_input[input_type]", with: "first_middle_and_last_name", visible: :all)
    expect(page).to have_checked_field("pages_name_settings_input[title_needed]", with: "true", visible: :all)
    click_button "Continue"
    expect(page.find_all(".govuk-summary-list__value")[1]).to have_text "First, middle and last names in separate boxes"
    expect(page.find_all(".govuk-summary-list__value")[2]).to have_text "Yes"
  end

  def check_selection_answer_settings
    expect(page.find("h1")).to have_text "Create a list of options"
    expect_page_to_have_no_axe_errors(page)
    expect(page.find("fieldset", text: "Should the list include an option for ‘None of the above’?")).to have_checked_field("Yes", visible: :all)
    expect(find_field("Option 1").value).to eq "Option 1"
    expect(find_field("Option 2").value).to eq "Option 2"
    click_button "Continue"
    expect(page.find_all(".govuk-summary-list__value")[1]).to have_text "2 options:"
    expect(page.find_all(".govuk-summary-list__value")[1]).to have_css("li", text: "Option 1")
    expect(page.find_all(".govuk-summary-list__value")[1]).to have_css("li", text: "Option 2")
    expect(page.find_all(".govuk-summary-list__value")[2]).to have_text "One option only"
    expect(page.find_all(".govuk-summary-list__value")[3]).to have_text "Yes"
  end

  def check_text_answer_settings
    expect(page.find("h1")).to have_text "How much text will people need to provide?"
    expect_page_to_have_no_axe_errors(page)
    expect(page).to have_checked_field("pages_text_settings_input[input_type]", with: "long_text", visible: :all)
    click_button "Continue"
    expect(page.find_all(".govuk-summary-list__value")[1]).to have_text "More than a single line of text"
  end
end
