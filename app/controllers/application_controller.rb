class ApplicationController < ActionController::API
  include ActionController::HttpAuthentication::Token::ControllerMethods
  include Pagy::Backend

  before_action :authenticate_with_api_key

  private

  def authenticate_with_api_key
    authenticate_or_request_with_http_token do |token, _options|
      @current_user = User.find_by(api_key: token)
    end
  end

  def current_user
    @current_user
  end

  def request_http_token_authentication(realm = "Application", message = nil)
    render json: { error: "Unauthorized" }, status: :unauthorized
  end
end
