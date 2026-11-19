class ApplicationController < ActionController::Base
  include Authentication
  # No browser-version gate: family members on older phones still need to submit duas.
end
