module PageListComponent
  module ErrorSummary
    class View < ApplicationComponent
      def initialize(form)
        super()
        @form = form
      end

      def self.page_error_id(page)
        "page-#{page.id}"
      end

      def self.generate_error_message(page)
        page_errors = page.routing_conditions.filter(&:warning_goto_page_before_routing_page)

        return if page_errors.blank?

        if Forms::RoutesInput.route_with_selection_options?(page)
          I18n.t("errors.routes.page_list.cannot_route_backwards_from_selection_page", question_number: page.position, count: page_errors.count)
        else
          I18n.t("errors.routes.page_list.cannot_route_backwards_from_generic_page", question_number: page.position)
        end
      end

      def errors_for_summary
        @form.pages.map { |page|
          error_message = self.class.generate_error_message(page)

          next if error_message.blank?

          OpenStruct.new(
            message: error_message,
            link: "##{self.class.page_error_id(page)}",
          )
        }.compact
      end
    end
  end
end
