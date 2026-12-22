## Take a form and an array of RouteInput objects and update the form's
# conditions to match the routes.
class Routes::SyncService
  attr_reader :form, :routes

  def initialize(form:, routes:)
    @form = form
    @routes = routes
    @saved_changes = nil
  end

  def sync_conditions_from_routes
    ActiveRecord::Base.transaction do
      update_or_create_conditions
      destroy_stale_conditions
    end

    @saved_changes if @saved_changes
  end

private

  def update_or_create_conditions
    routes.each do |route|
      # Conditions are only needed for non-default routing.
      next if route.goes_to_default_next_page? || redundant_route?(route)

      condition = Condition.find_or_initialize_by(
        routing_page_id: route.page_id,
        answer_value: route.answer_value.presence,
      )

      condition.assign_attributes(
        route.condition_attributes,
      )

      condition.save!

      @saved_changes |= condition.saved_changes?
    end
  end

  def destroy_stale_conditions
    default_routes = routes.select(&:goes_to_default_next_page?)
    redundant_routes = routes.select { |r| r.answer_value.present? && redundant_route?(r) }

    stale_routes = default_routes + redundant_routes + orphaned_generic_conditions

    # If there are no stale routes, there's nothing to destroy.
    return if stale_routes.none?

    stale_route_arrays = stale_routes.map do |route|
      [route.page_id, route.answer_value.presence]
    end

    stale_conditions = form.conditions.where(
      %i[routing_page_id answer_value] => stale_route_arrays,
    )

    destroyed_conditions = stale_conditions.destroy_all

    @saved_changes |= destroyed_conditions.any?
  end

  def orphaned_generic_conditions
    page_ids_with_only_option_routes = routes
      .select { |r| r.answer_value.present? }
      .map(&:page_id)
      .uniq
      .reject { |page_id| routes.any? { |r| r.page_id == page_id && r.answer_value.blank? } }

    return [] if page_ids_with_only_option_routes.empty?

    form.conditions
      .where(routing_page_id: page_ids_with_only_option_routes, answer_value: nil)
      .map { OpenStruct.new(page_id: it.routing_page_id, answer_value: nil) }
  end

  def redundant_route?(route)
    return false if route.answer_value.blank?

    configured_default_goto(route.page_id) == route.goto
  end

  def configured_default_goto(page_id)
    @default_goto_cache ||= {}
    return @default_goto_cache[page_id] if @default_goto_cache.key?(page_id)

    default_route = routes.find { |r| r.page_id == page_id && r.answer_value.blank? }

    default_goto = if default_route.nil?
                     persisted_generic_goto(page_id) || next_page_goto(page_id)
                   elsif default_route.goes_to_default_next_page?
                     next_page_goto(page_id)
                   else
                     default_route.goto
                   end
    @default_goto_cache[page_id] = default_goto
  end

  def persisted_generic_goto(page_id)
    condition = form.conditions.find_by(routing_page_id: page_id, answer_value: nil)
    return nil if condition.nil?

    if condition.skip_to_end?
      GotoValue::EndOfFormValue.new
    elsif condition.exit_page_id.present?
      GotoValue::ExitPage.new(condition.exit_page_id)
    else
      GotoValue::Page.new(condition.goto_page_id)
    end
  end

  def next_page_goto(page_id)
    page = form.pages.find(page_id)
    page.has_next_page? ? GotoValue::Page.new(page.next_page) : GotoValue::EndOfFormValue.new
  end
end
