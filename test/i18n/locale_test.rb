require "test_helper"

class LocaleTest < ActiveSupport::TestCase
  test "the app speaks Brazilian Portuguese by default" do
    assert_equal :"pt-BR", I18n.default_locale
  end

  test "dates are shown as dd/mm/aaaa" do
    assert_equal "21/12/2026", I18n.l(Date.new(2026, 12, 21))
  end
end
