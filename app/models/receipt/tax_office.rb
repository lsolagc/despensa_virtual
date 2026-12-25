require "net/http"

# Downloads the tax office's page about a Receipt. Each state has its own site,
# and the QR code says which. Returns the page's HTML, or nil when the site
# can't be reached or refuses to answer.
module Receipt::TaxOffice
  extend self

  TIMEOUT = 15 # seconds; these sites are slow
  MOST_REDIRECTS = 5
  MAX_PAGE_SIZE = 5.megabytes
  USER_AGENT = "DespensaVirtual/1.0 (https://github.com/lsolagc/despensa_virtual)"
  NETWORK_ERRORS = [ Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::ProtocolError, Net::HTTPBadResponse ].freeze

  def fetch(link)
    uri = link.uri
    (MOST_REDIRECTS + 1).times do
      response = get(uri)
      case response
      when Net::HTTPOK then return page(response)
      when Net::HTTPRedirection then uri = URI.join(uri, response["location"].to_s.gsub("|", "%7C"))
      else return warn_about("HTTP #{response.code}", uri)
      end
      return warn_about("untrusted redirect", uri) unless Receipt::Link.trusted?(uri)
    end
    warn_about("too many redirects", uri)
  rescue *NETWORK_ERRORS, URI::Error => error
    warn_about("#{error.class} (#{error.message})", uri)
  end

  private
    def get(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: TIMEOUT, read_timeout: TIMEOUT) do |http|
        http.get(uri.request_uri, "User-Agent" => USER_AGENT)
      end
    end

    # Older sites answer in ISO-8859-1.
    def page(response)
      return if response.body.bytesize > MAX_PAGE_SIZE

      html = response.body.dup.force_encoding(Encoding::UTF_8)
      html.valid_encoding? ? html : html.encode(Encoding::UTF_8, Encoding::ISO_8859_1)
    end

    # Only the host: the rest of the address identifies the purchase.
    def warn_about(problem, uri)
      Rails.logger.warn("Tax office: #{problem} from #{uri.host}")
      nil
    end
end
