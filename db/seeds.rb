# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Examples:
#
#   movies = Movie.create([{ name: "Star Wars" }, { name: "Lord of the Rings" }])
#   Character.create(name: "Luke", movie: movies.first)

if (HostingEnvironment.local_development? || HostingEnvironment.review?) && Brand.none?
  Brand.create!(
    slug: "toadstool-town",
    name: "Toadstool Town Council",
    header_background_colour: "#ffffff",
    border_colour: "#206c49",
    logo_alt_text: "Toadstool Town Council",
    logo_link: "https://www.toadstooltown.example.com",
    copyright_holder: "Toadstool Town Council",
    open_government_licence: true,
  )
  Brand.create!(
    slug: "dragonfly-district",
    name: "Dragonfly District Council",
    header_background_colour: "#ffffff",
    border_colour: "#4b0082",
    logo_alt_text: "Dragonfly District Council",
    logo_link: "https://www.dragonflydistrict.example.com",
    copyright_holder: "Dragonfly District Council",
  )
end

if (HostingEnvironment.local_development? || HostingEnvironment.review?) && User.none?

  gds = Organisation.find_or_create_by!(
    govuk_content_id: "af07d5a5-df63-4ddc-9383-6a666845ebe9",
    slug: "government-digital-service",
    name: "Government Digital Service",
    abbreviation: "GDS",
  )
  gds.organisation_domains.create! domain: "digital.cabinet-office.gov.uk"
  gds.organisation_domains.create! domain: "dsit.gov.uk"
  gds.brands = Brand.all

  # Create default super-admin
  default_user = User.create!({ email: "example@example.com",
                                organisation_slug: "government-digital-service",
                                organisation_content_id: "af07d5a5-df63-4ddc-9383-6a666845ebe9",
                                organisation: gds,
                                name: "A User",
                                role: :super_admin,
                                uid: "123456",
                                provider: :mock_user,
                                terms_agreed_at: Time.zone.now,
                                research_contact_status: :consented,
                                user_research_opted_in_at: Time.zone.now })

  MouSignature.create! user: default_user, organisation: gds, agreement_type: "crown"

  # create extra organisations
  test_org = Organisation.create! slug: "test-org", name: "Test Org", abbreviation: "TO"
  test_org.organisation_domains.create! domain: "digital.cabinet-office.gov.uk"
  test_org.organisation_domains.create! domain: "dsit.gov.uk"
  mot_org = Organisation.create! slug: "ministry-of-tests", name: "Ministry of Tests", abbreviation: "MOT"
  mot_org.organisation_domains.create! domain: "example.com"
  mot_org.organisation_domains.create! domain: "example.gov.uk"
  Organisation.create! slug: "department-for-testing", name: "Department for Testing", abbreviation: "DfT"
  Organisation.create! slug: "closed-org", name: "Closed Org", abbreviation: "CO", closed: true

  # create extra standard users
  User.create!(
    email: "phil@example.gov.uk",
    name: "Phil Mein",
    role: :standard,
    organisation: test_org,
    provider: :seed,
  )
  mot_user = User.create!(
    email: "subo@example.gov.uk",
    name: "Subo Mitt",
    role: :standard,
    organisation: mot_org,
    provider: :seed,
  )
  User.create!(
    email: "otto@example.gov.uk",
    name: "Otto Komplit",
    role: :standard,
    organisation: test_org,
    provider: :seed,
    research_contact_status: :consented,
    user_research_opted_in_at: Time.zone.now,
  )

  # create extra super admins
  craig = User.create!(
    email: "craig@example.gov.uk",
    name: "Craig",
    role: :super_admin,
    organisation: gds,
    created_at: Time.utc(2022, 3, 3, 9),
    last_signed_in_at: Time.utc(2022, 3, 3, 9),
    terms_agreed_at: Time.utc(2022, 3, 3, 9),
    provider: :seed,
  )
  User.create!(
    email: "bey@example.gov.uk",
    name: "Bey",
    role: :super_admin,
    organisation: gds,
    created_at: Time.utc(2023, 3, 11, 6, 26),
    last_signed_in_at: Time.utc(2023, 3, 11, 6, 26),
    terms_agreed_at: Time.utc(2023, 3, 11, 6, 26),
    provider: :seed,
  )
  User.create!(
    email: "taylor@example.gov.uk",
    name: "Taylor",
    role: :super_admin,
    organisation: gds,
    created_at: Time.utc(2024, 4, 22, 9, 30),
    last_signed_in_at: Time.utc(2024, 4, 22, 9, 30),
    terms_agreed_at: Time.utc(2024, 4, 22, 9, 30),
    provider: :seed,
    research_contact_status: :consented,
    user_research_opted_in_at: Time.utc(2024, 4, 22, 9, 30),
  )

  # create some test groups
  end_to_end_group = Group.create! name: "End to end tests", organisation: gds, status: :active
  smoke_test_group = Group.create! name: "Smoke tests", organisation: gds, status: :active
  test_group = Group.create! name: "Test Group", organisation: gds, creator: default_user, status: :active
  multiple_branches_test_group = Group.create! name: "Test Group with multiple branches", organisation: gds, creator: default_user, status: :active, multiple_branches_enabled: true
  Group.create! name: "Ministry of Tests forms", organisation: mot_org
  Group.create! name: "Ministry of Tests forms - secret!", organisation: mot_org, creator: mot_user

  Membership.create! user: default_user, group: end_to_end_group, added_by: default_user, role: :group_admin

  submission_email = ENV["EMAIL"].presence || `git config --get user.email`.strip.presence || "example@example.com"

  smoke_test_form = Form.create!(
    name: "Scheduled smoke test",
    creator_id: nil,
    pages: [
      Page.create(
        question_text: "A text question",
        hint_text: "No specific answer is required for the tests to pass",
        answer_type: "text",
        answer_settings: {
          input_type: "single_line",
        },
      ),
      Page.create(
        question_text: "A number question",
        hint_text: "No specific answer is required for the tests to pass",
        answer_type: "number",
      ),
      Page.create(
        question_text: "A full name question",
        hint_text: "No specific answer is required for the tests to pass",
        answer_type: "name",
        answer_settings: {
          input_type: "full_name",
          title_needed: false,
        },
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/privacy-notice",
    submission_email: "govuk-forms-automation-tests@digital.cabinet-office.gov.uk",
    support_url: "https://www.forms.service.gov.uk",
    support_url_text: "This form is for internal scheduled testing. Find out more about GOV.UK Forms.",
    what_happens_next_markdown: "This form is for the scheduled smoke tests only",
    share_preview_completed: true,
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :email,
        delivery_schedule: :immediate,
        formats: [],
      ),
    ],
  )
  smoke_test_form.set_task_status_service(TaskStatusService.new(form: smoke_test_form))
  smoke_test_form.make_live!

  e2e_s3_forms = Form.create!(
    name: "S3 submission test form",
    pages: [
      Page.create(
        question_text: "Single line of text",
        answer_type: "text",
        answer_settings: {
          input_type: "single_line",
        },
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/privacy-notice",
    submission_email:,
    support_email: "your.email+fakedata84701@gmail.com.gov.uk",
    support_phone: "08000800",
    what_happens_next_markdown: "Test",
    share_preview_completed: true,
    s3_bucket_region: "eu-west-2",
    s3_bucket_name: "govuk-forms-submissions-to-s3-test",
    s3_bucket_aws_account_id: "711966560482",
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :s3,
        delivery_schedule: :immediate,
        formats: %w[csv],
      ),
    ],
  )
  e2e_s3_forms.set_task_status_service(TaskStatusService.new(form: e2e_s3_forms))
  e2e_s3_forms.make_live!

  all_question_types_form = Form.create!(
    name: "All question types form",
    name_cy: "Ffurflen ar gyfer pob math o gwestiwn",
    creator_id: craig.id,
    pages: [
      Page.create(
        question_text: "Single line of text",
        question_text_cy: "Un llinell o destun",
        answer_type: "text",
        answer_settings: {
          input_type: "single_line",
        },
      ),
      Page.create(
        question_text: "Number",
        question_text_cy: "Rhif",
        answer_type: "number",
      ),
      Page.create(
        question_text: "Address",
        question_text_cy: "Cyfeiriad",
        answer_type: "address",
        answer_settings: {
          input_type: {
            international_address: false,
            uk_address: true,
          },
        },
      ),
      Page.create(
        question_text: "Company or organisation’s name",
        question_text_cy: "Enw’r cwmni neu’r sefydliad",
        answer_type: "organisation_name",
        is_optional: false,
        is_repeatable: true,
      ),
      Page.create(
        question_text: "Email address",
        question_text_cy: "E-bost",
        answer_type: "email",
      ),
      Page.create(
        question_text: "Date",
        question_text_cy: "Dyddiad",
        answer_type: "date",
        answer_settings: {
          input_type: "other_date",
        },
      ),
      Page.create(
        question_text: "National Insurance number",
        question_text_cy: "Rhif Yswiriant Gwladol",
        answer_type: "national_insurance_number",
      ),
      Page.create(
        question_text: "Phone number",
        question_text_cy: "Rhif ffôn",
        answer_type: "phone_number",
      ),
      Page.create(
        question_text: "Selection from a list of options",
        question_text_cy: "Dewis o restr o opsiynau",
        answer_type: "selection",
        answer_settings: {
          "only_one_option": "false",
          "selection_options": [
            { "name": "Option 1", value: "Option 1" },
            { "name": "Option 2", value: "Option 2" },
            { "name": "Option 3", value: "Option 3" },
          ],
        },
        answer_settings_cy: {
          "only_one_option": "false",
          "selection_options": [
            { "name": "Opsiwn 1", value: "Option 1" },
            { "name": "Opsiwn 2", value: "Option 2" },
            { "name": "Opsiwn 3", value: "Option 3" },
          ],
        },
        is_optional: true, # Include an option for 'None of the above'
      ),
      Page.create(
        question_text: "More than a single line of text",
        question_text_cy: "Mwy nag un llinell o destun",
        answer_type: "text",
        answer_settings: {
          input_type: "long_text",
        },
        is_optional: true,
      ),
      Page.create(
        question_text: "Upload a file",
        question_text_cy: "Uwchlwytho ffeil",
        page_heading: "File upload",
        page_heading_cy: "Uwchlwytho ffeil",
        guidance_markdown: "This is an example of a file upload question, and an example of a question with guidance text.\r\n\r\n## Guidance text\r\n\r\nGuidance text allows limited text formatting including:\r\n\r\n* Ordered lists\r\n* Unordered lists\r\n* [Links](#)\r\n\r\n### Markdown formatting\r\n\r\nGuidance text is formatted using Markdown syntax, however not all Markdown styles are allowed; for instance trying to use bold or italic text will result in a validation error.",
        guidance_markdown_cy: "Dyma enghraifft o gwestiwn sy'n gofyn am uwchlwytho ffeil, ac enghraifft o gwestiwn sy'n cynnwys testun canllaw.\r\n\r\n## Testun canllaw\r\n\r\nMae testun canllaw yn caniatáu fformatio testun cyfyngedig, gan gynnwys:\r\n\r\n* Rhestrau wedi'u rhifo\r\n* Rhestrau heb eu rhifo\r\n* [Dolenni](#)\r\n\r\n### Fformatio Markdown\r\n\r\nCaiff testun canllaw ei fformatio gan ddefnyddio cystrawen Markdown; fodd bynnag, ni chaniateir pob arddull Markdown. Er enghraifft, bydd ceisio defnyddio testun trwm neu italig yn arwain at wall dilysu.",
        answer_type: "file",
        is_optional: true,
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_markdown_cy: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/privacy-notice",
    privacy_policy_url_cy: "https://www.gov.uk/help/welsh-privacy-notice",
    submission_email:,
    support_email: "your.email+fakedata84701@gmail.com.gov.uk",
    support_email_cy: "welsh-your.email+fakedata84701@gmail.com.gov.uk",
    support_phone: "08000800",
    support_phone_cy: "0800 WELSH",
    what_happens_next_markdown: "Test",
    what_happens_next_markdown_cy: "Prawf",
    share_preview_completed: true,
    save_and_return: "enabled",
    send_copy_of_answers: "enabled",
    available_languages: %w[en cy],
    welsh_completed: true,
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :email,
        delivery_schedule: :immediate,
        formats: [],
      ),
    ],
  )
  all_question_types_form.set_task_status_service(TaskStatusService.new(form: all_question_types_form))
  all_question_types_form.make_live!

  branch_route_form = Form.create!(
    name: "Branch route form",
    pages: [
      Page.create(
        question_text: "Are you eligible to submit this form?",
        answer_type: "selection",
        answer_settings: {
          only_one_option: "true",
          selection_options: [
            { "name": "Yes", value: "Yes" },
            { "name": "No", value: "No" },
          ],
        },
      ),
      Page.create(
        question_text: "How many times have you filled out this form?",
        answer_type: "selection",
        answer_settings: {
          only_one_option: "true",
          selection_options: [
            { "name": "Once", value: "Once" },
            { "name": "More than once", value: "More than once" },
          ],
        },
      ),
      Page.create(
        question_text: "What’s your name?",
        answer_type: "name",
        answer_settings: {
          input_type: "full_name",
          title_needed: false,
        },
      ),
      Page.create(
        question_text: "What’s your email address?",
        answer_type: "email",
      ),
      Page.create(
        question_text: "What was the reference of your previous submission?",
        answer_type: "text",
        answer_settings: {
          input_type: "single_line",
        },
      ),
      Page.create(
        question_text: "What’s your answer?",
        answer_type: "text",
        answer_settings: {
          input_type: "single_line",
        },
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/privacy-notice",
    submission_email:,
    support_email: "your.email+fakedata84701@gmail.com.gov.uk",
    support_phone: "08000800",
    what_happens_next_markdown: "Test",
    share_preview_completed: true,
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :email,
        delivery_schedule: :immediate,
        formats: [],
      ),
    ],
  )
  Condition.create!(
    check_page: branch_route_form.pages.second,
    routing_page: branch_route_form.pages.second,
    goto_page: branch_route_form.pages.fifth,
    answer_value: "More than once",
  )
  Condition.create!(
    check_page: branch_route_form.pages.second,
    routing_page: branch_route_form.pages.fourth,
    goto_page: branch_route_form.pages.last,
    answer_value: nil,
  )
  Condition.create!(
    check_page: branch_route_form.pages.first,
    routing_page: branch_route_form.pages.first,
    goto_page: nil,
    answer_value: "No",
    exit_page: ExitPage.create!(
      question_page: branch_route_form.pages.first,
      heading: "You are not eligible to submit this form",
      markdown: <<~MARKDOWN,
        To complete this form you must:

          - Be over 16
          - Confirmed that you are eligible to submit this form
      MARKDOWN
    ),
    exit_page_heading: ExitPage.last.heading,
    exit_page_markdown: ExitPage.last.markdown,
  )
  branch_route_form.set_task_status_service(TaskStatusService.new(form: branch_route_form))
  branch_route_form.reload.make_live!

  none_of_the_above_form = Form.create!(
    name: "None of the above form",
    pages: [
      Page.create(
        question_text: "Which option do you want?",
        answer_type: "selection",
        answer_settings: {
          only_one_option: "true",
          selection_options: [
            { "name": "The first option", value: "The first option" },
            { "name": "The second option", value: "The second option" },
          ],
          none_of_the_above_question: {
            question_text: "What other option could you possibly want?",
            is_optional: "true",
          },
        },
        is_optional: true,
      ),
      Page.create(
        question_text: "What is your favourite number?",
        answer_type: "selection",
        answer_settings: {
          only_one_option: "true",
          selection_options: (0..100).map do |number|
            { "name": number, value: number }
          end,
          none_of_the_above_question: {
            question_text: "Enter a number",
            is_optional: "false",
          },
        },
        is_optional: true,
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/privacy-notice",
    submission_email:,
    support_email: "your.email+fakedata84701@gmail.com.gov.uk",
    support_phone: "08000800",
    what_happens_next_markdown: "Test",
    share_preview_completed: true,
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :email,
        delivery_schedule: :immediate,
        formats: [],
      ),
    ],
  )
  none_of_the_above_form.set_task_status_service(TaskStatusService.new(form: none_of_the_above_form))
  none_of_the_above_form.make_live!

  welsh_form = Form.create!(
    name: "Welsh form",
    name_cy: "Ffurflen Gymraeg",
    pages: [
      Page.create(
        question_text: "What’s your name?",
        question_text_cy: "Beth yw eich enw?",
        answer_type: "name",
        hint_text: "Enter your name as it appears on your licence.",
        hint_text_cy: "Rhowch eich enw fel y mae’n ymddangos ar eich trwydded.",
        answer_settings: {
          input_type: "full_name",
          title_needed: false,
        },
      ),
      Page.create(
        question_text: "What’s your email address?",
        question_text_cy: "Beth yw eich cyfeiriad e-bost?",
        answer_type: "email",
        page_heading: "Email",
        page_heading_cy: "E-bost",
        guidance_markdown: "We'll use your email to:\n\n- contact you if there are any issues with your submission\n\n- send you your digital licence",
        guidance_markdown_cy: "Byddwn yn defnyddio eich cyfeiriad e-bost i:\n\n- gysylltu â chi os byddwch yn cael unrhyw broblemau gyda’ch cyflwyniad\n\n- anfonwch eich trwydded digidol atoch",
      ),
      Page.create(
        question_text: "What was the reference of your previous submission?",
        question_text_cy: "Beth oedd cyfeirnod eich cyflwyniad blaenorol?",
        answer_type: "text",
        answer_settings: {
          input_type: "single_line",
        },
      ),
      Page.create(
        question_text: "What’s your answer?",
        question_text_cy: "Beth yw eich ateb?",
        answer_type: "text",
        answer_settings: {
          input_type: "single_line",
        },
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_markdown_cy: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/welsh-privacy-notice",
    privacy_policy_url_cy: "https://www.gov.uk/help/welsh-privacy-notice",
    submission_email:,
    support_email: "your.email+fakedata84701@gmail.com.gov.uk",
    support_email_cy: "welsh-your.email+fakedata84701@gmail.com.gov.uk",
    support_phone: "08000800",
    support_phone_cy: "welsh 08000800",
    what_happens_next_markdown: "If you have not received a response within 5 working days, [contact our user support team](https://example.com).",
    what_happens_next_markdown_cy: "Os nad ydych wedi derbyn ymateb o fewn 5 diwrnod gwaith, [cysylltwch â'n tîm cymorth defnyddwyr](https://example.com).",
    share_preview_completed: true,
    available_languages: %w[en cy],
    welsh_completed: true,
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :email,
        delivery_schedule: :immediate,
        formats: [],
      ),
    ],
  )

  welsh_form.set_task_status_service(TaskStatusService.new(form: welsh_form))
  welsh_form.make_live!

  multiple_branch_form = Form.create!(
    name: "Multiple branch form",
    pages: [
      Page.create(
        question_text: "Do you currently live in the UK?",
        answer_type: "selection",
        answer_settings: {
          only_one_option: "true",
          selection_options: [
            { "name": "Yes", value: "Yes" },
            { "name": "No", value: "No" },
          ],
        },
      ),
      Page.create(
        question_text: "Where do you currently live?",
        answer_type: "selection",
        answer_settings: {
          only_one_option: "true",
          selection_options: [
            { "name": "England", value: "England" },
            { "name": "Scotland", value: "Scotland" },
            { "name": "Wales", value: "Wales" },
            { "name": "Northern Ireland", value: "Northern Ireland" },
            { "name": "Isle of Man", value: "Isle of Man" },
            { "name": "Jersey", value: "Jersey" },
            { "name": "Guernsey", value: "Guernsey" },
            { "name": "Alderney", value: "Alderney" },
            { "name": "Gibraltar", value: "Gibraltar" },
            { "name": "Inaccessible Island", value: "Inaccessible Island" },
            { "name": "Falkland Islands", value: "Falkland Islands" },
          ],
        },
      ),
      Page.create(
        question_text: "How many years have you lived in England?",
        answer_type: "number",
      ),
      Page.create(
        question_text: "How many years have you lived in Scotland?",
        answer_type: "number",
      ),
      Page.create(
        question_text: "How many years have you lived in Wales?",
        answer_type: "number",
      ),
      Page.create(
        question_text: "How many years have you lived in Northern Ireland?",
        answer_type: "number",
      ),
      Page.create(
        question_text: "How many years have you lived in the United Kingdom?",
        answer_type: "number",
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/privacy-notice",
    submission_email:,
    support_email: "your.email+fakedata84701@gmail.com.gov.uk",
    support_phone: "08000800",
    what_happens_next_markdown: "Test",
    share_preview_completed: true,
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :email,
        delivery_schedule: :immediate,
        formats: [],
      ),
    ],
  )
  Condition.create!(
    check_page: multiple_branch_form.pages[0],
    routing_page: multiple_branch_form.pages[0],
    answer_value: "No",
    exit_page: ExitPage.create!(
      question_page: multiple_branch_form.pages[0],
      heading: "You are not eligible for this service",
      markdown: "You must live in the United Kingdom to use this service.",
    ),
    exit_page_heading: ExitPage.last.heading,
    exit_page_markdown: ExitPage.last.markdown,
  )
  Condition.create!(
    check_page: nil,
    routing_page: multiple_branch_form.pages[2],
    goto_page: multiple_branch_form.pages.last,
    answer_value: nil,
  )
  Condition.create!(
    check_page: multiple_branch_form.pages[1],
    routing_page: multiple_branch_form.pages[1],
    goto_page: multiple_branch_form.pages[3],
    answer_value: "Scotland",
  )
  Condition.create!(
    check_page: nil,
    routing_page: multiple_branch_form.pages[3],
    goto_page: multiple_branch_form.pages.last,
    answer_value: nil,
  )
  Condition.create!(
    check_page: multiple_branch_form.pages[1],
    routing_page: multiple_branch_form.pages[1],
    goto_page: multiple_branch_form.pages[4],
    answer_value: "Wales",
  )
  Condition.create!(
    check_page: nil,
    routing_page: multiple_branch_form.pages[4],
    goto_page: multiple_branch_form.pages.last,
    answer_value: nil,
  )
  Condition.create!(
    check_page: multiple_branch_form.pages[1],
    routing_page: multiple_branch_form.pages[1],
    goto_page: multiple_branch_form.pages[5],
    answer_value: "Northern Ireland",
  )
  multiple_branch_form.set_task_status_service(TaskStatusService.new(form: multiple_branch_form))
  multiple_branch_form.make_live!

  multiple_exit_pages_form = Form.create!(
    name: "Multiple exit pages form",
    pages: [
      Page.build(
        question_text: "Selection question with multiple exit pages",
        answer_type: "selection",
        answer_settings: {
          only_one_option: "true",
          selection_options: [
            { "name": "Option 1", "value": "Option 1" },
            { "name": "Go to exit page 1", "value": "Go to exit page 1" },
            { "name": "Go to exit page 2", "value": "Go to exit page 2" },
          ],
        },
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/privacy-notice",
    submission_email:,
    support_email: "your.email+fakedata84701@gmail.com.gov.uk",
    support_phone: "08000800",
    what_happens_next_markdown: "Test",
    share_preview_completed: true,
    send_copy_of_answers: "enabled",
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :email,
        delivery_schedule: :immediate,
        formats: [],
      ),
    ],
  )
  Condition.create!(
    check_page: multiple_exit_pages_form.pages.first,
    routing_page: multiple_exit_pages_form.pages.first,
    goto_page: nil,
    answer_value: "Go to exit page 1",
    exit_page: ExitPage.create!(
      question_page: multiple_exit_pages_form.pages.first,
      heading: "Exit page 1",
      markdown: "This is exit page 1.",
    ),
    exit_page_heading: ExitPage.last.heading,
    exit_page_markdown: ExitPage.last.markdown,
  )
  Condition.create!(
    check_page: multiple_exit_pages_form.pages.first,
    routing_page: multiple_exit_pages_form.pages.first,
    goto_page: nil,
    answer_value: "Go to exit page 2",
    exit_page: ExitPage.create!(
      question_page: multiple_exit_pages_form.pages.first,
      heading: "Exit page 2",
      markdown: "This is exit page 2.",
    ),
    exit_page_heading: ExitPage.last.heading,
    exit_page_markdown: ExitPage.last.markdown,
  )
  multiple_exit_pages_form.set_task_status_service(TaskStatusService.new(form: multiple_exit_pages_form))
  multiple_exit_pages_form.reload.make_live!

  copy_of_answers_form = Form.create!(
    name: "Copy of answers form",
    pages: [
      Page.create(
        question_text: "What is your full name?",
        answer_type: "name",
        answer_settings: {
          input_type: "full_name",
          title_needed: false,
        },
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/privacy-notice",
    submission_email:,
    support_email: "your.email+fakedata84701@gmail.com.gov.uk",
    support_phone: "08000800",
    what_happens_next_markdown: "Test",
    share_preview_completed: true,
    send_copy_of_answers: "enabled",
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :email,
        delivery_schedule: :immediate,
        formats: [],
      ),
    ],
  )
  copy_of_answers_form.set_task_status_service(TaskStatusService.new(form: multiple_branch_form))
  copy_of_answers_form.make_live!

  save_and_return_form = Form.create!(
    name: "Saved form for returning to",
    pages: [
      Page.create(
        question_text: "What is your full name?",
        answer_type: "name",
        answer_settings: {
          input_type: "full_name",
          title_needed: false,
        },
        is_optional: false,
      ),
      Page.create(
        question_text: "What’s your email address?",
        answer_type: "email",
      ),
    ],
    question_section_completed: true,
    declaration_markdown: "",
    declaration_section_completed: true,
    privacy_policy_url: "https://www.gov.uk/help/privacy-notice",
    submission_email:,
    support_email: "your.email+fakedata84701@gmail.com.gov.uk",
    support_phone: "08000800",
    what_happens_next_markdown: "Test",
    share_preview_completed: true,
    save_and_return: "enabled",
    delivery_configurations: [
      DeliveryConfiguration.create(
        delivery_method: :email,
        delivery_schedule: :immediate,
        formats: [],
      ),
    ],
  )

  save_and_return_form.set_task_status_service(TaskStatusService.new(form: multiple_branch_form))
  save_and_return_form.make_live!

  # add forms to groups
  GroupForm.create! group: smoke_test_group, form_id: smoke_test_form.id
  GroupForm.create! group: smoke_test_group, form_id: e2e_s3_forms.id
  GroupForm.create! group: test_group, form_id: all_question_types_form.id
  GroupForm.create! group: test_group, form_id: branch_route_form.id
  GroupForm.create! group: test_group, form_id: none_of_the_above_form.id
  GroupForm.create! group: test_group, form_id: welsh_form.id
  GroupForm.create! group: multiple_branches_test_group, form_id: multiple_branch_form.id
  GroupForm.create! group: multiple_branches_test_group, form_id: multiple_exit_pages_form.id
  GroupForm.create! group: test_group, form_id: copy_of_answers_form.id
  GroupForm.create! group: test_group, form_id: save_and_return_form.id
end
