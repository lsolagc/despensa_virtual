require "test_helper"
require "capybara/cuprite"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # A phone-sized window, since the app is used from an Android phone.
  def self.driven_by_chrome(name: nil, **browser_options)
    browser_options["no-sandbox"] = nil if ENV["CI"]
    driven_by :cuprite, screen_size: [ 412, 915 ], options: {
      name: name,
      headless: true,
      browser_path: ENV["BROWSER_PATH"],
      process_timeout: 20,
      browser_options: browser_options
    }.compact
  end

  driven_by_chrome
end
