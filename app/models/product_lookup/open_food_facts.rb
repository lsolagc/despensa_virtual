require "net/http"

# Adapter for the Open Food Facts API v2 product endpoint. Returns the
# fields Product Lookup needs, or nil when the product isn't there or the
# API can't answer quickly. https://openfoodfacts.github.io/openfoodfacts-server/api/
module ProductLookup::OpenFoodFacts
  extend self

  ENDPOINT = "https://world.openfoodfacts.org/api/v2/product/"
  FIELDS = %w[ product_name product_name_pt brands quantity image_front_url ].freeze
  # Open Food Facts asks every app to name itself, so it can reach out
  # instead of blocking unknown traffic.
  USER_AGENT = "DespensaVirtual/1.0 (https://github.com/lsolagc/despensa_virtual)"
  TIMEOUT = 3 # seconds
  MAX_PICTURE_SIZE = 5.megabytes
  NETWORK_ERRORS = [ Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::ProtocolError ].freeze

  def fetch(barcode)
    response = get(URI("#{ENDPOINT}#{barcode}?fields=#{FIELDS.join(",")}"))
    return unless response.is_a?(Net::HTTPOK)

    body = JSON.parse(response.body)
    body["product"] if body["status"] == 1
  rescue JSON::ParserError => error
    warn_about error, barcode
  end

  # Downloads a picture +url+ from the product details, as a blob ready to
  # attach. nil when it can't be had.
  def download_picture(url)
    uri = URI(url.to_s)
    return unless uri.is_a?(URI::HTTPS)

    response = get(uri)
    if response.is_a?(Net::HTTPOK) && response.content_type.to_s.start_with?("image/") && response.body.bytesize <= MAX_PICTURE_SIZE
      ActiveStorage::Blob.create_and_upload!(io: StringIO.new(response.body), filename: File.basename(uri.path))
    end
  end

  private
    # The response, or nil when Open Food Facts can't be reached in time.
    def get(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: TIMEOUT, read_timeout: TIMEOUT) do |http|
        http.get(uri.request_uri, "User-Agent" => USER_AGENT)
      end
    rescue *NETWORK_ERRORS => error
      warn_about error, uri
    end

    def warn_about(error, subject)
      Rails.logger.warn("Open Food Facts: #{error.class} (#{error.message}) for #{subject}")
      nil
    end
end
