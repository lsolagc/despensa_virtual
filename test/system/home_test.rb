require "application_system_test_case"

class HomeTest < ApplicationSystemTestCase
  test "the home screen is titled Despensa and speaks Brazilian Portuguese" do
    visit root_url

    assert_selector "h1", text: "Despensa"
    assert_selector "html[lang='pt-BR']", visible: :all
  end
end
