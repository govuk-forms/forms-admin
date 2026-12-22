class Forms::RoutesInput < BaseInput
  include ActionView::Helpers::FormTagHelper

  attr_accessor :form, :routes

  validate :routes_are_valid

  def self.routes_type(page)
    if page.selection_question_with_one_option?
      if too_many_selection_options?(page)
        if existing_selection_options_routes?(page)
          :existing_selection_options_routes
        else
          :generic_route
        end
      else
        :selection_options_routes
      end
    else
      :generic_route
    end
  end

  def self.route_with_selection_options?(page)
    %i[
      selection_options_routes
      existing_selection_options_routes
    ].include? routes_type(page)
  end

  def self.too_many_selection_options?(page)
    page.answer_settings["selection_options"].length > 10
  end

  def self.existing_selection_options_routes?(page)
    page.routing_conditions.any? { it.answer_value.present? }
  end

  def self.can_have_exit_pages?(page)
    route_with_selection_options?(page) ||
      (page.selection_question_with_one_option? && too_many_selection_options?(page))
  end

  def initialize(attributes = {})
    @form = attributes.delete(:form)
    super
  end

  def submit
    return false if invalid?

    changes_saved = Routes::SyncService.new(form:, routes:).sync_conditions_from_routes
    form.save_question_changes! if changes_saved

    true
  end

  def assign_form_values
    self.routes = Routes::BuildService.new(form:).build_routes
    self
  end

  def routes_attributes=(attributes)
    page_ids = attributes.values.map { |attrs| attrs["page_id"] }.compact
    pages_by_id = form.pages.where(id: page_ids).index_by(&:id)

    route_build_service = Routes::BuildService.new(form:)
    goto_type = GotoValueType.new

    @routes = attributes.values.map { |route_attrs|
      page = pages_by_id[route_attrs["page_id"].to_i]
      next unless page # Skip if page not found or doesn't belong to form

      # Cast route_attrs["goto"] to a GotoValue object before using it
      # If goto is poitning to a page, we pass it in to the RouteInput now,
      # rather than needed to look it up later
      goto = goto_type.cast(route_attrs["goto"])
      goto_page = pages_by_id[goto.page_id] if goto.is_a?(GotoValue::Page)

      for_default_route = route_attrs["answer_value"].blank?

      Forms::RouteInput.new(
        route_attrs.symbolize_keys.merge(
          page:,
          goto:,
          goto_page:,
          goto_options: route_build_service.options_for_goto_page(page, goto, for_default_route:),
        ),
      )
    }.compact
  end

  def routes_are_valid
    return if routes.nil?

    routes.each.with_index do |route, index|
      next if route.valid?

      route.errors.each do |error|
        attribute_key = "routes_attributes[#{index}][#{error.attribute}]"
        error_field_id = field_id(:forms_routes_input_routes_attributes, error.attribute, index: index)

        errors.add(attribute_key, error.message, url: "##{error_field_id}")
      end
    end
  end
end
