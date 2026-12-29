require "rails_helper"

feature "Adding routes to a form", type: :feature do
  let(:pages) do
    [
      build(:page, :with_selection_settings, selection_options_count: 3, question_text: "Choose an option"),
      build(:page, :with_text_settings, question_text: "Question in first branch"),
      build(:page, :with_text_settings, question_text: "Question in second branch"),
      build(:page, :with_text_settings, question_text: "Question in third branch"),
    ]
  end
  let(:form) { create :form, :with_pages, pages: }
  let(:group) { create(:group, organisation: standard_user.organisation) }

  before do
    form.update!(group:)
    create(:membership, group:, user: standard_user, added_by: standard_user)

    login_as standard_user
  end

  scenario "Adding branching to a form" do
    when_viewing_a_forms_questions
    and_i_want_to_add_routes
    then_i_should_see_the_routes_page

    when_i_select_routes_for_questions
    and_save_the_routes
    then_i_should_see_the_add_and_edit_questions_page
    and_i_should_see_the_routes
  end

private

  def when_viewing_a_forms_questions
    visit form_pages_path(form.id)
    then_i_should_see_the_add_and_edit_questions_page
    expect(page).to have_css(".govuk-summary-list__row", count: 4)
  end

  def and_i_want_to_add_routes
    click_on "Add routes"
  end

  def then_i_should_see_the_routes_page
    expect(page.find("h1")).to have_text "Edit question routes"
    expect_page_to_have_no_axe_errors(page)
  end

  def when_i_select_routes_for_questions
    within(page.find("h2", text: "1. Choose an option").ancestor("li")) do
      select("Question in second branch", from: "If option 2 (Option 2), go to:")
      select("Question in third branch", from: "If option 3 (Option 3), go to:")
    end

    within(page.find("h2", text: "2. Question in first branch").ancestor("li")) do
      select("End of the form", from: "After question 2, go to:")
    end

    within(page.find("h2", text: "3. Question in second branch").ancestor("li")) do
      select("End of the form", from: "After question 3, go to:")
    end
  end

  def and_save_the_routes
    click_on "Save"
  end

  def then_i_should_see_the_add_and_edit_questions_page
    expect(page.find("h1")).to have_text "Add and edit your questions"
    expect_page_to_have_no_axe_errors(page)
  end

  def and_i_should_see_the_routes
    expect(page).to have_css(".govuk-summary-list__row", count: 7)
    expect(page).to have_text "Question 1’s routes"
    expect(page).to have_text "Go to 3, ‘Question in second branch’ if the answer is:\n‘Option 2’"
    expect(page).to have_text "Go to 4, ‘Question in third branch’ if the answer is:\n‘Option 3’"
    expect(page).to have_text "Question 2’s route\nGo to the end of the form"
    expect(page).to have_text "Question 3’s route\nGo to the end of the form"
  end
end
