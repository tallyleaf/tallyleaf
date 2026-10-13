ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require "minitest/mock"

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)

    fixtures :all
  end
end

module ActionDispatch
  class IntegrationTest
    # Every user fixture's password is "password".
    def sign_in_as(user, account: nil)
      post session_path, params: { email: user.email, password: "password", account_id: account&.id }
    end
  end
end
