# The address in a Receipt's QR code: the tax office's page about that Receipt.
# It comes from a picture, so it is only trusted when it leads to a
# government site and carries a real Access Key.
class Receipt::Link
  GOVERNMENT_HOST = /\.gov\.br\z/
  ACCESS_KEY = /(?<!\d)\d{44}(?!\d)/

  attr_reader :uri, :access_key

  # Returns nil when the text is not a Receipt's address.
  def self.parse(text)
    # The separators of the QR code's fields are not allowed in an address.
    text = text.to_s.strip
    uri = URI.parse(text.gsub("|", "%7C"))
    access_key = text[ACCESS_KEY]
    new(uri, access_key) if trusted?(uri) && valid_key?(access_key)
  rescue URI::InvalidURIError
    nil
  end

  def self.trusted?(uri)
    uri.is_a?(URI::HTTP) && uri.port == uri.default_port && uri.userinfo.nil? && GOVERNMENT_HOST.match?(uri.host.to_s.downcase)
  end

  # The last digit checks the other 43 (modulo 11, weights 2 to 9).
  def self.valid_key?(access_key)
    return false if access_key.nil?

    *digits, check = access_key.chars.map(&:to_i)
    rest = digits.reverse.each_with_index.sum { |digit, place| digit * (2 + place % 8) } % 11
    check == (rest < 2 ? 0 : 11 - rest)
  end

  def initialize(uri, access_key)
    @uri = uri
    @access_key = access_key
  end
end
