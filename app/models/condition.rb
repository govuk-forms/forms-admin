class Condition < ApplicationRecord
  include ConditionMethods
  extend Mobility

  NONE_OF_THE_ABOVE = :none_of_the_above.to_s

  belongs_to :routing_page, class_name: "Page"
  belongs_to :check_page, class_name: "Page", optional: true
  belongs_to :goto_page, class_name: "Page", optional: true

  has_one :form, through: :routing_page
  belongs_to :exit_page, optional: true, autosave: true

  before_destroy :destroy_postconditions
  before_validation :sync_exit_page, if: :legacy_exit_page_content_assigned?
  after_save { @legacy_exit_page_content_assigned = false }

  translates :exit_page_heading
  translates :exit_page_markdown, presence: false # Without presence here, the value is nil if set to ""

  alias_method :legacy_exit_page_heading, :exit_page_heading
  alias_method :legacy_exit_page_heading=, :exit_page_heading=
  def legacy_exit_page_heading_cy = legacy_exit_page_heading(locale: :cy)
  alias_method :legacy_exit_page_markdown, :exit_page_markdown
  alias_method :legacy_exit_page_markdown=, :exit_page_markdown=
  def legacy_exit_page_markdown_cy = legacy_exit_page_markdown(locale: :cy)

  def sync_exit_page
    if legacy_exit_page_heading.present? && legacy_exit_page_markdown.present?
      self.exit_page ||= build_exit_page(question_page: routing_page)

      exit_page.heading = legacy_exit_page_heading
      exit_page.markdown = legacy_exit_page_markdown
      exit_page.heading_cy = legacy_exit_page_heading_cy
      exit_page.markdown_cy = legacy_exit_page_markdown_cy
    end

    if (legacy_exit_page_heading.blank? || legacy_exit_page_markdown.blank?) && (exit_page_heading_changed? || exit_page_markdown_changed?)
      exit_page&.mark_for_destruction
    end
  end

  def self.create_and_update_form!(**args)
    condition = Condition.new(**args)

    condition.save_and_update_form
    condition
  end

  def save_and_update_form
    save!
    form.save_question_changes!
  end

  def destroy_and_update_form!
    exit_page.presence&.destroy!
    destroy! && form.save_question_changes!
  end

  def validation_errors
    [
      warning_goto_page_doesnt_exist,
      warning_answer_doesnt_exist,
      warning_routing_to_next_page,
      warning_goto_page_before_routing_page,
    ].compact
  end

  def exit_page_heading(locale: nil, **options)
    exit_page&.heading(locale:, **options) || legacy_exit_page_heading(locale:, **options)
  end

  def exit_page_heading=(value, locale: nil, **options)
    @legacy_exit_page_content_assigned = true
    public_send(:legacy_exit_page_heading=, value, locale: locale, **options)
  end

  def exit_page_heading_cy
    exit_page&.heading_cy || legacy_exit_page_heading_cy
  end

  def exit_page_markdown(locale: nil, **options)
    exit_page&.markdown(locale:, **options) || legacy_exit_page_markdown(locale:, **options)
  end

  def exit_page_markdown=(value, locale: nil, **options)
    @legacy_exit_page_content_assigned = true
    public_send(:legacy_exit_page_markdown=, value, locale: locale, **options)
  end

  def exit_page_markdown_cy
    exit_page&.markdown_cy || legacy_exit_page_markdown_cy
  end

  def warning_goto_page_doesnt_exist
    return nil if is_exit_page?
    # goto_page_id isn't needed if the route is skipping to the end of the form
    return nil if is_end_of_form?

    page = form.pages.find_by(id: goto_page_id)
    return nil if page.present?

    DataStruct.new(name: "goto_page_doesnt_exist")
  end

  def warning_answer_doesnt_exist
    return nil if answer_value.nil?

    answer_options = check_page&.answer_settings&.dig("selection_options")&.pluck("name")
    return nil if answer_options.blank? || answer_options.include?(answer_value) || answer_value == NONE_OF_THE_ABOVE && check_page.is_optional?

    DataStruct.new(name: "answer_value_doesnt_exist")
  end

  def warning_routing_to_next_page
    return nil if check_page.nil? || (goto_page.nil? && !is_end_of_form?)

    return DataStruct.new(name: "cannot_route_to_next_page") if goes_to_default_route?

    nil
  end

  def warning_goto_page_before_routing_page
    if goto_page.present? && (goto_page.position <= routing_page.position)
      DataStruct.new(name: "cannot_have_goto_page_before_routing_page")
    end
  end

  def is_end_of_form?
    goto_page.nil? && skip_to_end
  end

  def has_routing_errors
    validation_errors.any?
  end

  alias_method :has_routing_errors?, :has_routing_errors

  def errors_with_fields
    error_fields = {
      answer_value_doesnt_exist: :answer_value,
      goto_page_doesnt_exist: :goto_page_id,
      cannot_have_goto_page_before_routing_page: :goto_page_id,
      cannot_route_to_next_page: :goto_page_id,
    }
    validation_errors.map do |error|
      { name: error[:name], field: error_fields[error[:name].to_sym] || :answer_value }
    end
  end

  def as_json(options = {})
    super(options.reverse_merge(
      methods: %i[validation_errors has_routing_errors],
    ))
  end

  def as_form_document_condition
    data = as_json(
      only: %i[id answer_value skip_to_end exit_page_id exit_page_heading exit_page_markdown created_at updated_at],
      methods: %i[validation_errors],
    )
    data.merge(
      "routing_page_id" => routing_page&.external_id,
      "check_page_id" => check_page&.external_id,
      "goto_page_id" => goto_page&.external_id,
    )
  end

  def normalise_welsh!
    # If the condition has been destroyed, update! will raise an error
    return if destroyed?

    update!(exit_page_heading_cy: nil, exit_page_markdown_cy: nil) unless is_exit_page?
  end

  def option_index
    if answer_value == NONE_OF_THE_ABOVE
      routing_page.answer_settings.selection_options.length + 1
    else
      routing_page.answer_settings.selection_options.find_index { |option| option["value"] == answer_value } + 1
    end
  end

private

  def legacy_exit_page_content_assigned?
    @legacy_exit_page_content_assigned.present?
  end

  def has_precondition?
    check_page_id && check_page_id != routing_page_id && !check_page.routing_conditions.empty?
  end

  def destroy_postconditions
    return if check_page.nil?

    postconditions = check_page.check_conditions.filter { it != self && it.routing_page_id != it.check_page_id }
    postconditions.each(&:destroy!)
  end

  def goes_to_default_route?
    if answer_value.present?
      default_condition = routing_page.routing_conditions.find { |condition| condition.answer_value.nil? }
      if default_condition
        same_destination_as?(default_condition)
      else
        goes_to_next_sequential_page?
      end
    else
      goes_to_next_sequential_page?
    end
  end

  def goes_to_next_sequential_page?
    routing_page_position = routing_page.position
    goto_page_position = is_end_of_form? ? form.pages.last.position + 1 : goto_page.position
    goto_page_position == (routing_page_position + 1)
  end

  def same_destination_as?(other)
    if is_end_of_form?
      other.is_end_of_form?
    elsif exit_page_id.present?
      exit_page_id == other.exit_page_id
    else
      goto_page_id == other.goto_page_id
    end
  end
end
