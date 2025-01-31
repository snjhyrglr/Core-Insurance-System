module Api::Nonlife::Authorizable
  extend ActiveSupport::Concern

  included do
    protect_from_forgery except: [:create, :index], if: -> { request.format.json? }
    before_action :authorize_api_token
    skip_before_action :authenticate_user!

    private
      def authorize_api_token
        api_token = request.headers['Authorization']
        expected_token = ENV['TREASURY_API_TOKEN']
        # Rails.logger.info "#{api_token} - #{expected_token}"

        # Check if the token matches
        unless api_token.present? && api_token == "Bearer #{expected_token}"
          render json: { error: "Unauthorized User" }, status: :unauthorized
        end
      end
  end
end
