require "net/http"

# A visit to the tax office's page about a Receipt. Each state has its own site,
# and the QR code says which. The answers are the pages' HTML, or nil when the
# site can't be reached or refuses to answer.
class Receipt::TaxOffice
  TIMEOUT = 15 # seconds; these sites are slow
  MOST_REDIRECTS = 5
  MAX_PAGE_SIZE = 20.megabytes # the detailed page takes some 15 KB per item
  DETAILS_BUTTON = "btnVisualizarAbas"
  USER_AGENT = "DespensaVirtual/1.0 (https://github.com/lsolagc/despensa_virtual)"
  DROPPED = [ EOFError, Errno::ECONNRESET, OpenSSL::SSL::SSLError ].freeze
  NETWORK_ERRORS = [ Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::ProtocolError, Net::HTTPBadResponse ].freeze

  def initialize(link)
    @link = link
    @cookies = Hash.new { |cookies, host| cookies[host] = {} }
  end

  # The page the QR code leads to, with the store's code of each item.
  def summary
    @summary ||= visit(@link.uri)
  end

  # What the button "Visualizar em abas" of that page opens, with the Barcode
  # and the discount of each item. nil also when there is no such button.
  def details
    form = Nokogiri::HTML5(summary.to_s).at_css("form:has([name='#{DETAILS_BUTTON}'])")
    return if form.nil?

    fields = form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"].to_s ] }
    visit(address(form["action"].to_s, from: @summary_uri), fields.merge("__EVENTTARGET" => DETAILS_BUTTON))
  end

  private
    # Follows redirects, never out of government sites. The site sometimes drops
    # a connection without answering, so that request is repeated once.
    def visit(uri, fields = nil)
      dropped = false
      (MOST_REDIRECTS + 1).times do
        return warn_about("untrusted address", uri) unless Receipt::Link.trusted?(uri)

        begin
          response = request(uri, fields)
        rescue *DROPPED
          raise if dropped
          dropped = true
          retry
        end
        case response
        when Net::HTTPOK
          @summary_uri ||= uri
          return page(response)
        when Net::HTTPRedirection then uri, fields = address(response["location"].to_s, from: uri), nil
        else return warn_about("HTTP #{response.code}", uri)
        end
      end
      warn_about("too many redirects", uri)
    rescue *NETWORK_ERRORS, URI::Error => error
      warn_about("#{error.class} (#{error.message})", uri)
    end

    def address(text, from:)
      URI.join(from, text.gsub("|", "%7C"))
    end

    def request(uri, fields)
      request = (fields ? Net::HTTP::Post : Net::HTTP::Get).new(uri, "User-Agent" => USER_AGENT)
      request.set_form_data(fields) if fields
      cookies = @cookies[uri.host]
      request["Cookie"] = cookies.map { |name, value| "#{name}=#{value}" }.join("; ") if cookies.any?

      response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: TIMEOUT, read_timeout: TIMEOUT) do |http|
        http.request(request)
      end
      response.get_fields("set-cookie")&.each do |cookie|
        name, value = cookie.split(";").first.split("=", 2)
        cookies[name] = value
      end
      response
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
