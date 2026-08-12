class ApplicationController < ActionController::API
  include Auth::Authenticatable
  include ErrorHandling
end
