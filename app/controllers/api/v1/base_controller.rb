module Api
  module V1
    class BaseController < ApplicationController
      rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
      rescue_from ActiveRecord::RecordNotDestroyed, with: :render_not_destroyed
      rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable_entity
      rescue_from ActionController::ParameterMissing, with: :render_bad_request
      rescue_from ActiveRecord::RecordNotSaved, with: :render_invalid_transition
      rescue_from Reader::BorrowingRefused, with: :render_borrowing_refused

      private

      def render_not_found
        render_error("resource_not_found", "Resource not found", status: :not_found)
      end

      def render_unprocessable_entity(error)
        refusal = error.record.errors.find { it.type.in?(%i[reader_has_overdue_borrowings borrowing_limit_reached]) }
        return render_error(refusal.type.to_s, refusal.message, status: :conflict) if refusal

        render_error("validation_failed", "Validation failed", details: error.record.errors.full_messages, status: :unprocessable_entity)
      end

      def render_bad_request(error)
        render_error("bad_request", error.message, status: :bad_request)
      end

      def render_not_destroyed(error)
        render_error("resource_not_destroyed", error.record.errors.full_messages.to_sentence, status: :conflict)
      end

      def render_invalid_transition(error)
        render_error("invalid_transition", error.message, status: :conflict)
      end

      def render_borrowing_refused(error)
        render_error(error.code, error.message, status: :conflict)
      end

      def render_error(code, message, status:, details: nil)
        error = { code:, message: }
        error[:details] = details if details
        render json: { error: }, status:
      end
    end
  end
end
