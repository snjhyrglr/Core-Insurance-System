module Api::Nonlife::Authorizable
  extend ActiveSupport::Concern

  included do
    protect_from_forgery with: :null_session, if: -> { request.format.json? }
    before_action :authorize_api_token
    skip_before_action :authenticate_user!

    private

    def authorize_api_token
      api_token = request.headers['Authorization']
      expected_token = Rails.application.credentials.api[:nonlife_token]

      unless api_token.present? && ActiveSupport::SecurityUtils.secure_compare(api_token, "Bearer #{expected_token}")
        render json: { error: "Unauthorized", code: "invalid_token" }, status: :unauthorized
      end
    end
  end
end
