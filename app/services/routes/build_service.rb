##
# Takes a form (with pages and conditions) and builds an array of RouteInput objects
# based on the pages and conditions.
class Routes::BuildService
  END_OF_FORM_OPTION = [I18n.t("page_conditions.end_of_form"), GotoValue::EndOfFormValue.new].freeze
  NONE_OF_THE_ABOVE_OPTION = DataStruct.new(value: Condition::NONE_OF_THE_ABOVE, name: I18n.t("page_conditions.none_of_the_above"))

  attr_reader :form

  def initialize(form:)
    @form = form
  end

  def build_routes
    conditions_by_key = form.conditions.index_by do |c|
      [c.routing_page_id, c.answer_value.presence]
    end

    form.pages.flat_map do |page|
      routes_type = Forms::RoutesInput.routes_type(page)
      case routes_type
      when :selection_options_routes
        build_routes_for_selection_page(page, conditions_by_key)
      when :existing_selection_options_routes
        build_routes_for_existing_conditions_for_selection_page(
          page, conditions_by_key,
          include_default_route: page.has_options_without_routes?
        )
      when :generic_route
        build_route_for_generic_page(page, conditions_by_key)
      else
        raise "Unexpected routes type :#{routes_type}"
      end
    end
  end

  def options_for_goto_page(page, selected = nil, for_default_route: false)
    next_page = form.next_page_after(page)

    # If there's no next page then it's the last page of the form.
    # We only need options for this page if there's an error that needs correcting.
    if next_page.nil?
      selected_page = if selected.is_a?(GotoValue::Page)
                        matching_page = form.pages.find { |p| selected.page_id == p.id }
                        option_for_select(matching_page) if matching_page
                      end

      if for_default_route
        return (exit_pages(page) + [
          selected_page,
          [END_OF_FORM_OPTION.first, GotoValue::DefaultValue.new],
        ]).compact
      end

      return (exit_pages(page) + [
        selected_page,
        END_OF_FORM_OPTION,
      ]).compact
    end

    # Don't include the current page or pages before in the options,
    # unless the goto page for the existing condition is before the current page,
    # in which case do include that one.
    next_page_id = next_page.id
    drop = true

    options = all_goto_options.filter_map do |option|
      value = option.second

      if drop
        if value == GotoValue::Page.new(next_page_id)
          drop = false
          for_default_route ? [option.first, GotoValue::DefaultValue.new] : option
        elsif selected && value == selected
          option
        end
      else
        option
      end
    end

    exit_pages(page) + options
  end

  def exit_pages(page)
    exit_pages_positions = ExitPage.positions_for_page(page)

    page.exit_pages.in_order_of(:id, exit_pages_positions.keys, filter: false).map do |exit_page|
      ["Exit page #{exit_pages_positions[exit_page.id]}: #{exit_page.heading}", GotoValue::ExitPage.new(exit_page.id)]
    end
  end

  def build_new_route(page)
    Forms::RouteInput.new(
      page_id: page.id,
      page:,
      goto_options: options_for_goto_page(page),
    )
  end

  def build_existing_routes_from_params(page, existing_routes_params)
    return [] if existing_routes_params.blank?

    goto_type = GotoValueType.new

    existing_routes_params.values.map do |route_attrs|
      goto = goto_type.cast(route_attrs[:goto])
      Forms::RouteInput.new(
        page_id: page.id,
        page:,
        answer_value: route_attrs[:answer_value],
        goto:,
        goto_options: options_for_goto_page(page, goto),
      )
    end
  end

  def create_route_from_params(page, params, existing_routes: [])
    route_input = Forms::RouteInput.new(
      params.merge(page:, page_id: page.id),
    )
    new_route_blank = params[:answer_value].blank? && params[:goto].blank?
    route_input.validate_presence = !(new_route_blank && existing_routes_changed?(page, existing_routes))
    route_input.goto_options = options_for_goto_page(page)

    if route_input.valid?
      routes_to_sync = new_route_blank ? existing_routes : existing_routes + [route_input]
      changes_saved = Routes::SyncService.new(form:, routes: routes_to_sync).sync_conditions_from_routes
      form.save_question_changes! if changes_saved
    end

    route_input
  end

  def build_routes_for_existing_conditions_for_selection_page(page, conditions_by_key, include_default_route: false)
    routes = build_routes_for_selection_page(page, conditions_by_key, existing_only: true)
    routes << build_default_route_for_selection_page(page, conditions_by_key) if include_default_route
    routes
  end

private

  def build_default_route_for_selection_page(page, conditions_by_key)
    key = [page.id, nil]
    condition = conditions_by_key[key]

    selected = GotoValue::Page.new(condition.goto_page_id) if condition&.goto_page_id.present?
    Forms::RouteInput.new(
      id: condition&.id,
      page_id: page.id,
      page:,
      goto: goto_for_default_route(condition, page),
      goto_page: condition&.goto_page,
      goto_options: options_for_goto_page(page, selected, for_default_route: true),
    )
  end

  def existing_routes_changed?(page, submitted_routes)
    return false if submitted_routes.empty?

    saved_conditions = page.routing_conditions.reload.index_by { |c| c.answer_value.presence }

    submitted_routes.any? do |route|
      saved_condition = saved_conditions[route.answer_value]
      saved_condition.nil? || goto_value_for(saved_condition) != route.goto
    end
  end

  def build_routes_for_selection_page(page, conditions_by_key, existing_only: false)
    options = page.answer_settings&.selection_options&.dup || []

    options << NONE_OF_THE_ABOVE_OPTION if page.is_optional

    options.filter_map do |option|
      answer_value = option["value"]
      key = [page.id, answer_value]
      condition = conditions_by_key[key]
      goto = condition ? goto_value_for(condition) : inherited_goto_for(page)

      next if existing_only && condition.nil?

      Forms::RouteInput.new(
        id: condition&.id,
        page_id: page.id,
        page:,
        answer_value:,
        goto:,
        goto_page: condition&.goto_page,
        goto_options: options_for_goto_page(page, goto),
      )
    end
  end

  def build_route_for_generic_page(page, conditions_by_key)
    key = [page.id, nil]
    condition = conditions_by_key[key]

    selected = GotoValue::Page.new(condition&.goto_page_id) if condition&.goto_page_id.present?
    [
      Forms::RouteInput.new(
        id: condition&.id,
        page_id: page.id,
        page:,
        goto: goto_for_default_route(condition, page),
        goto_page: condition&.goto_page,
        goto_options: options_for_goto_page(page, selected, for_default_route: true),
      ),
    ]
  end

  def option_for_select(page)
    ["#{page.position}. #{page.question_text}", GotoValue::Page.new(page.id)]
  end

  def all_goto_options
    @all_goto_options ||= begin
      page_opts = form.pages.map { |p| option_for_select(p) }
      page_opts + [END_OF_FORM_OPTION]
    end
  end

  def goto_value_for(condition)
    return GotoValue::DefaultValue.new unless condition

    if condition.skip_to_end?
      GotoValue::EndOfFormValue.new
    elsif condition.exit_page_id.present?
      GotoValue::ExitPage.new(condition.exit_page_id)
    else
      GotoValue::Page.new(condition.goto_page_id)
    end
  end

  def goto_for_default_route(condition, page)
    value = goto_value_for(condition)
    next_page = form.next_page_after(page)

    if next_page
      return GotoValue::DefaultValue.new if value == GotoValue::Page.new(next_page.id)
    elsif value.is_a?(GotoValue::EndOfFormValue)
      return GotoValue::DefaultValue.new
    end

    value
  end

  def inherited_goto_for(page)
    next_page = form.next_page_after(page)
    default_condition = page.routing_conditions.find { |c| c.answer_value.nil? }

    if default_condition
      goto_value_for(default_condition)
    elsif next_page
      GotoValue::Page.new(next_page.id)
    else
      GotoValue::EndOfFormValue.new
    end
  end
end
