FactoryBot.define do
  factory :route_input, class: "Forms::RouteInput" do
    transient do
      page do
        association :page, :with_selection_settings,
                    selection_options: [
                      { name: "Yes", value: "Yes" },
                      { name: "No", value: "No" },
                    ]
      end
      goto_page { association :page }
    end

    # Assign attributes based on the transient page object.
    page_id { page.id }
    answer_value { "Yes" }
    goto { GotoValue::Page.new(goto_page.id) }

    after(:build) do |route_input, evaluator|
      route_input.page = evaluator.page
      route_input.goto_page = evaluator.goto_page
    end

    trait :default do
      goto { GotoValue::DefaultValue.new }
      goto_page { nil }
    end

    trait :check_your_answers do
      goto { GotoValue::EndOfFormValue.new }
      goto_page { nil }
    end
  end
end
