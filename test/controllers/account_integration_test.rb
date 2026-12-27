require "test_helper"

class AccountIntegrationTest < ActionDispatch::IntegrationTest
  setup do
    @admin = users(:one)
    @member = users(:member)
    @account = accounts(:one)
  end

  # Account deletion destroys all sessions across all users
  test "account deletion destroys all sessions across all users" do
    # Create sessions for both admin and member
    @admin.sessions.create!(ip_address: "1.1.1.1", user_agent: "Admin Browser")
    @member.sessions.create!(ip_address: "2.2.2.2", user_agent: "Member Browser")

    initial_session_count = Session.where(user_id: @account.user_ids).count
    assert initial_session_count > 0

    sign_in_as(@admin)
    delete account_url, params: {password: "password"}

    assert_equal 0, Session.where(user_id: @account.user_ids).count
  end
end
