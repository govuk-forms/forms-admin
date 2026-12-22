class Forms::RouteInput < BaseInput
  include ActiveModel::Attributes

  attribute :id # id of the Condition
  attribute :page_id, :integer
  attribute :goto, GotoValueType.new
  attribute :answer_value

  attr_accessor :page, :goto_page, :goto_options, :validate_presence

  validates :answer_value, presence: true, if: :validate_presence
  validates :answer_value, inclusion: { in: ->(input) { input.answer_options.map(&:value) }, allow_blank: true }, if: :validate_answer_value_inclusion?

  validates :goto, presence: true, if: :validate_presence
  validates :goto, inclusion: { in: ->(input) { input.goto_options.map(&:last) }, allow_blank: true }, if: -> { goto_options.present? }

  validate :route_is_not_backwards

  def goes_to_default_next_page?
    goto.is_a?(GotoValue::DefaultValue)
  end

  def goes_to_end_of_form?
    goto.is_a?(GotoValue::EndOfFormValue)
  end

  def goes_to_exit?
    goto.is_a?(GotoValue::ExitPage)
  end

  def goes_to_page?
    goto.is_a?(GotoValue::Page)
  end

  def condition_attributes
    case goto
    when GotoValue::DefaultValue
      nil
    when GotoValue::EndOfFormValue
      { goto_page_id: nil, skip_to_end: true, check_page_id: page.id, exit_page_id: nil, exit_page_heading: nil, exit_page_markdown: nil }
    when GotoValue::Page
      { goto_page_id: goto.page_id, skip_to_end: false, check_page_id: page.id, exit_page_id: nil, exit_page_heading: nil, exit_page_markdown: nil }
    when GotoValue::ExitPage
      { goto_page_id: nil, skip_to_end: false, check_page_id: page.id, exit_page_id: goto.exit_page_id }
    end
  end

  def label_text
    if selection_options_route?
      answer_value_label = answer_value == Condition::NONE_OF_THE_ABOVE ? I18n.t("page_conditions.none_of_the_above") : answer_value
      return "If option #{option_index} (#{answer_value_label}), go to:"
    end

    return I18n.t("routes.show.all_other_options_label") if page.routing_conditions.any? { it.answer_value.present? }

    "After question #{page.position}, go to:"
  end

  def answer_options
    existing_answer_values = page.routing_conditions.map(&:answer_value)
    options = page.answer_settings.selection_options
                 .reject { |option| existing_answer_values.include?(option[:name]) }
                 .map { |option| OpenStruct.new(value: option[:name], label: option[:name]) }
    if page.is_optional && existing_answer_values.exclude?(Condition::NONE_OF_THE_ABOVE)
      options << OpenStruct.new(value: Condition::NONE_OF_THE_ABOVE, label: I18n.t("page_conditions.none_of_the_above"))
    end
    options
  end

private

  def generic_route?
    answer_value.nil?
  end

  def selection_options_route?
    !generic_route?
  end

  def route_is_not_backwards
    return if !goes_to_page? || goto_page.nil?

    return if goto_page.position > page.position

    errors.add(:goto, :backwards_route, message: error_message_for_backwards_route)
  end

  def goto_is_in_goto_values
    return if goto.blank?

    allowed_values = goto_options.map(&:last)
    return if allowed_values.include?(goto)

    errors.add(:goto, :inclusion)
  end

  def validate_answer_value_inclusion?
    return false if answer_value.blank?
    return false if page.blank?
    return false if answer_value_unchanged_from_condition?

    true
  end

  def answer_value_unchanged_from_condition?
    return false if id.blank?

    condition = Condition.find_by(id:)
    return false if condition.blank?

    condition.answer_value == answer_value
  end

  def error_message_for_backwards_route
    if selection_options_route?
      I18n.t("errors.routes.cannot_route_backwards_from_selection_page", question_number: page.position, option_number: option_index)
    else
      I18n.t("errors.routes.cannot_route_backwards_from_generic_page", question_number: page.position)
    end
  end

  def option_index
    if answer_value == Condition::NONE_OF_THE_ABOVE
      page.answer_settings.selection_options.length + 1
    else
      page.answer_settings.selection_options.find_index { |option| option["value"] == answer_value } + 1
    end
  end
end
