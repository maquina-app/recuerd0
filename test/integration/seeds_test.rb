require "test_helper"
require "minitest/mock"

# The container runs db:prepare on boot, which loads db/seeds.rb into a new database.
class SeedsTest < ActionDispatch::IntegrationTest
  test "a deployed instance gets no account from the seeds" do
    assert_no_difference ["Account.count", "User.count", "Workspace.count"] do
      Rails.stub(:env, ActiveSupport::EnvironmentInquirer.new("production")) do
        Rails.application.load_seed
      end
    end

    assert_not User.exists?(email_address: "demo@recuerd0.com")
  end
end
