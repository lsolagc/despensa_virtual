require "test_helper"

class RealHttpTest < ActiveSupport::TestCase
  test "tests never reach the internet" do
    assert_raises(WebMock::NetConnectNotAllowedError) do
      Net::HTTP.get(URI("https://world.openfoodfacts.org/"))
    end
  end
end
