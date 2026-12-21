require "test_helper"
require "capybara/cuprite"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # A phone-sized window, since the app is used from an Android phone.
  driven_by :cuprite, screen_size: [ 412, 915 ], options: {
    headless: true,
    browser_path: ENV["BROWSER_PATH"],
    process_timeout: 20,
    browser_options: ENV["CI"] ? { "no-sandbox" => nil } : {}
  }
end
