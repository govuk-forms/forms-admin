class Pages::RoutesController < PagesController
  def show
    route_summary_card_data_presenter = RouteSummaryCardDataPresenter.new(form: current_form, page:)

    render locals: { current_form:, page:, route_summary_card_data_presenter: }
  end

  def new
    authorize current_form, :can_edit_form?
    return redirect_to routes_path(form_id: current_form.id) unless page.selection_question_with_one_option?

    build_service = Routes::BuildService.new(form: current_form)
    route_input = build_service.build_new_route(page)
    render locals: { current_form:, page:, route_input:, existing_routes: }
  end

  def create
    authorize current_form, :can_edit_form?
    return redirect_to routes_path(form_id: current_form.id) unless page.selection_question_with_one_option?

    build_service = Routes::BuildService.new(form: current_form)
    route_input = build_service.create_route_from_params(page, route_input_params, existing_routes: build_existing_routes_from_params)

    if route_input.valid?
      if params[:save_and_add_another]
        page.routing_conditions.reload

        new_route_input = build_service.build_new_route(page)

        if new_route_input.answer_options.empty?
          redirect_to routes_path(form_id: current_form.id), success: t("banner.success.page.route_saved", question_number: page.position)
        else
          flash.now[:success] = t("banner.success.page.route_saved", question_number: page.position)
          render :new, locals: { current_form:, page:, route_input: new_route_input, existing_routes: }
        end
      else
        redirect_to routes_path(form_id: current_form.id), success: t("banner.success.page.route_saved", question_number: page.position)
      end
    else
      render :new, locals: { current_form:, page:, route_input:, existing_routes: build_existing_routes_from_params }, status: :unprocessable_content
    end
  end

  def delete
    @delete_confirmation_input = Pages::Routes::DeleteConfirmationInput.new
    render locals: { current_form:, page:, delete_confirmation_input: @delete_confirmation_input }
  end

  def destroy
    @delete_confirmation_input = Pages::Routes::DeleteConfirmationInput.new(delete_confirmation_input_params)

    if @delete_confirmation_input.submit
      if @delete_confirmation_input.confirmed?
        return redirect_to form_pages_path, success: t("banner.success.page_routes_deleted", question_number: current_form.page_number(page))
      end
    else
      return render :delete, locals: { current_form:, page:, delete_confirmation_input: @delete_confirmation_input }, status: :unprocessable_content
    end

    redirect_to show_routes_path(form_id: current_form.id, page_id: page.id)
  end

private

  def existing_routes
    build_service = Routes::BuildService.new(form: current_form)
    conditions_by_key = page.routing_conditions.index_by { [it.routing_page_id, it.answer_value.presence] }
    build_service.build_routes_for_existing_conditions_for_selection_page(page, conditions_by_key)
  end

  def build_existing_routes_from_params
    build_service = Routes::BuildService.new(form: current_form)
    build_service.build_existing_routes_from_params(page, existing_routes_params)
  end

  def route_input_params
    params.require(:forms_route_input).permit(:answer_value, :goto)
  end

  def existing_routes_params
    params.permit(existing_routes: %i[page_id answer_value goto])[:existing_routes]
  end

  def delete_confirmation_input_params
    params.require(:pages_routes_delete_confirmation_input).permit(:confirm).merge(form: current_form, page: page)
  end
end
