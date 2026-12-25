require "application_system_test_case"

class InstallSystemTest < ApplicationSystemTestCase
  test "Chrome can install the app, named in Portuguese, with its icons and colours" do
    visit root_url

    assert_empty installability_errors, "Chrome would not offer to install the app"

    manifest = app_manifest
    assert_equal "Despensa Virtual", manifest["name"]
    assert_equal "Despensa", manifest["short_name"]
    assert_equal "pt-BR", manifest["lang"]
    assert_equal "#1a7f37", manifest["theme_color"]
    assert_equal [ "192x192", "512x512" ], manifest["icons"].map { |icon| icon["sizes"] }.uniq.sort
  end

  private
    # Asks Chrome itself, through the DevTools protocol, what it thinks of the
    # page as an app. Test windows are incognito, which only Chrome minds.
    def installability_errors
      Timeout.timeout(10) do
        loop do
          errors = page.driver.browser.page.command("Page.getInstallabilityErrors")["installabilityErrors"]
            .map { |error| error["errorId"] } - [ "in-incognito" ]
          return errors unless errors.include?("no-matching-service-worker")

          sleep 0.2
        end
      end
    end

    def app_manifest
      JSON.parse(page.driver.browser.page.command("Page.getAppManifest")["data"])
    end
end
