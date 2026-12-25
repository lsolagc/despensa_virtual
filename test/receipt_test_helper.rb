# Stands in for São Paulo's tax office, which shows a Receipt in two steps.
module ReceiptTestHelper
  ACCESS_KEY = "35261212345678000195650010000123451123456785"
  PAGES = "https://www.nfce.fazenda.sp.gov.br/NFCeConsultaPublica/Paginas"
  ADDRESS = "#{PAGES}/ConsultaQRCode.aspx?p=#{ACCESS_KEY}%7C3%7C1"
  BUTTON = "#{PAGES}/ConsultaResponsiva/ConsultaResumida.aspx"
  DETAILS = "#{PAGES}/ConsultaPublica.aspx"

  def stub_tax_office(page: "page.html", details: "detailed_page.html")
    stub_request(:get, ADDRESS).to_return(**receipt_page(page), headers: { "Set-Cookie" => "session=1; path=/; HttpOnly" })
    stub_request(:post, BUTTON).to_return(status: 302, headers: { "Location" => "../ConsultaPublica.aspx" })
    details ? stub_request(:get, DETAILS).to_return(**receipt_page(details)) : stub_request(:get, DETAILS).to_raise(EOFError)
  end

  def receipt_page(name) = { body: file_fixture("receipts/#{name}").read }

  def receipt_photo = file_fixture("receipts/bent.jpg")

  def read_receipt = ReceiptReading.call(receipt_photo.to_s)
end
