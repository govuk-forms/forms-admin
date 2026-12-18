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
      destroy_redundant_conditions
    end

    @saved_changes if @saved_changes
  end

private

  def update_or_create_conditions
    routes.each do |route|
      # Conditions are only needed for non-default routing.
      next if route.goes_to_default_next_page?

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

    # If there are no routes marked as default, there's nothing to destroy.
    return if default_routes.none?

    stale_route_pairs = default_routes.map do |route|
      [route.page_id, route.answer_value.presence]
    end

    stale_conditions = form.conditions.where(
      %i[routing_page_id answer_value] => stale_route_pairs,
    )

    destroyed_conditions = stale_conditions.destroy_all

    @saved_changes |= destroyed_conditions.any?
  end

  def destroy_redundant_conditions
    page_ids = routes.map(&:page_id).uniq

    form.conditions.reload.where(routing_page_id: page_ids).where.not(answer_value: nil).find_each do |condition|
      next unless condition.warning_routing_to_next_page

      condition.destroy!
      @saved_changes = true
    end
  end
end
