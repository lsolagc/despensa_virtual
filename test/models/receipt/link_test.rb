require "test_helper"

class Receipt::LinkTest < ActiveSupport::TestCase
  ACCESS_KEY = "35261212345678000195650010000123451123456785"

  test "takes the Access Key out of a tax office's address" do
    link = Receipt::Link.parse("http://www.fazenda.pr.gov.br/nfce/qrcode?p=#{ACCESS_KEY}|2|1|1|A1B2")

    assert_equal ACCESS_KEY, link.access_key
    assert_equal "http://www.fazenda.pr.gov.br/nfce/qrcode?p=#{ACCESS_KEY}%7C2%7C1%7C1%7CA1B2", link.uri.to_s
  end

  test "refuses what doesn't lead to a government site" do
    [ "https://example.com/?p=", "https://sp.gov.br.example.com/?p=", "https://gov.br@example.com/?p=", "https://sp.gov.br:8080/?p=",
      "https://localhost/?p=", "ftp://sp.gov.br/?p=", "" ].each do |address|
      assert_nil Receipt::Link.parse("#{address}#{ACCESS_KEY}"), address
    end
  end

  test "refuses a wrong Access Key, or none" do
    assert_nil Receipt::Link.parse("https://www.nfce.fazenda.sp.gov.br/qrcode?p=#{ACCESS_KEY.sub(/5\z/, "4")}|3|1")
    assert_nil Receipt::Link.parse("https://www.nfce.fazenda.sp.gov.br/")
    assert_nil Receipt::Link.parse(nil)
  end
end
