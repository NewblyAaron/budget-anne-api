module ErrorHandling
  extend ActiveSupport::Concern

  included do
    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :handle_record_invalid
    rescue_from ActionController::ParameterMissing, with: :handle_parameter_missing
  end

  private

  def handle_not_found(exception)
    render json: { error: "#{exception.model} not found.", code: "not_found" }, status: :not_found
  end

  def handle_record_invalid(exception)
    render json: {
      error: exception.record.errors.full_messages.to_sentence,
      details: exception.record.errors.messages,
      code: "validation_failed"
    }, status: :unprocessable_entity
  end

  def handle_parameter_missing(exception)
    render json: { error: exception.message, code: "parameter_missing" }, status: :bad_request
  end
end
