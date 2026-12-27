require "test_helper"

class Analytics::ApiRequestTest < ActiveSupport::TestCase
  test "validates presence of http_method, path, and status" do
    api_request = Analytics::ApiRequest.new
    assert_not api_request.valid?
    assert_includes api_request.errors[:http_method], "can't be blank"
    assert_includes api_request.errors[:path], "can't be blank"
    assert_includes api_request.errors[:status], "can't be blank"
  end
end
