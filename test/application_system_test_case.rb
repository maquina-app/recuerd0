require "test_helper"
require "capybara/selenium/driver"
require "capybara/selenium/driver_specializations/chrome_driver"

# Capybara 3.40 resets Chrome by clearing the storage of origin "*", which recent
# Chrome versions reject. Clear the test server's origin instead. Remove this
# once Capybara releases a fix.
Capybara::Selenium::Driver::ChromeDriver.prepend(Module.new do
  private

  def execute_cdp(command, params = {})
    params = params.merge(origin: Capybara.current_session.server_url) if params[:origin] == "*"
    super
  end
end)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400] do |options|
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
  end
end
