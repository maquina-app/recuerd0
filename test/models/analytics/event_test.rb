require "test_helper"

class Analytics::EventTest < ActiveSupport::TestCase
  test "validates presence of event_type" do
    event = Analytics::Event.new(event_type: nil)
    assert_not event.valid?
    assert_includes event.errors[:event_type], "can't be blank"
  end
end
