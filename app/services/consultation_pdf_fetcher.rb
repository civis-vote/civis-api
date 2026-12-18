require 'net/http'
require 'resolv'
require 'ipaddr'
require 'tempfile'

# Downloads a consultation's source PDF from a public URL.
#
#   ConsultationPdfFetcher.download(url) do |io, filename|
#     consultation.consultation_pdf.attach(io:, filename:, content_type: 'application/pdf')
#   end
#
# Raises ConsultationPdfFetcher::Error with a user-facing message when the URL
# is not reachable, does not point at a PDF, or the file is too large.
class ConsultationPdfFetcher
  class Error < StandardError; end

  MAX_SIZE = 50.megabytes
  MAX_REDIRECTS = 5
  OPEN_TIMEOUT = 15
  READ_TIMEOUT = 60
  PDF_SIGNATURE = '%PDF-'.b.freeze
  USER_AGENT = 'Mozilla/5.0 (compatible; CivisConsultationImporter/1.0)'.freeze
  MAX_ISSUER_FETCHES = 4
  MISSING_ISSUER_ERRORS = [
    OpenSSL::X509::V_ERR_UNABLE_TO_GET_ISSUER_CERT_LOCALLY,
    OpenSSL::X509::V_ERR_UNABLE_TO_GET_ISSUER_CERT
  ].freeze

  def self.download(url, &)
    new(url).download(&)
  end

  # Only fetch from public addresses, so an import cannot reach internal services.
  # Returns the resolved IP address to connect to.
  def self.public_address(host)
    address = Resolv.getaddress(host)
    ip = IPAddr.new(address)
    raise Error, 'URL points to a private network address' if ip.private? || ip.loopback? || ip.link_local? || ip.to_i.zero?

    address
  rescue Resolv::ResolvError, IPAddr::InvalidAddressError
    raise Error, "Could not resolve host #{host}"
  end

  def initialize(url)
    @url = url.to_s.strip
  end

  def download
    tempfile = Tempfile.new(['consultation', '.pdf'], binmode: true)
    filename = fetch_to(parse_uri(@url), tempfile, MAX_REDIRECTS)
    tempfile.rewind
    raise Error, 'URL did not return a PDF file' unless tempfile.read(PDF_SIGNATURE.bytesize).to_s.b == PDF_SIGNATURE

    tempfile.rewind
    yield tempfile, filename
  ensure
    tempfile&.close!
  end

  private

  # Many government sites send an incomplete certificate chain. Browsers fill
  # the gap by downloading the missing issuer from the certificate's "CA Issuers"
  # link; do the same and retry. Verification stays on: the chain must still
  # end at a root in the system trust store.
  def fetch_to(uri, tempfile, redirects_left)
    issuer_fetches = 0
    begin
      request(uri, tempfile, redirects_left)
    rescue OpenSSL::SSL::SSLError => e
      cert = @cert_missing_issuer
      raise Error, "Download failed: #{e.message}" unless cert && issuer_fetches < MAX_ISSUER_FETCHES && IssuerCache.add_issuer_of(cert)

      issuer_fetches += 1
      retry
    end
  end

  def request(uri, tempfile, redirects_left)
    address = self.class.public_address(uri.host)
    http = Net::HTTP.new(uri.host, uri.port)
    http.ipaddr = address
    http.use_ssl = uri.scheme == 'https'
    http.open_timeout = OPEN_TIMEOUT
    http.read_timeout = READ_TIMEOUT
    configure_tls(http) if http.use_ssl?

    http.start do
      http.request_get(uri.request_uri, 'User-Agent' => USER_AGENT, 'Accept' => 'application/pdf,*/*') do |response|
        case response
        when Net::HTTPSuccess
          write_body(response, tempfile)
          return filename_for(response, uri)
        when Net::HTTPRedirection
          raise Error, 'Too many redirects' if redirects_left.zero?

          return fetch_to(parse_uri(URI.join(uri, response['location']).to_s), tempfile, redirects_left - 1)
        else
          raise Error, "Download failed with HTTP #{response.code}"
        end
      end
    end
  rescue Error
    raise
  rescue Timeout::Error, Net::OpenTimeout, Net::ReadTimeout
    raise Error, 'Download timed out'
  rescue SocketError, SystemCallError, IOError, URI::Error => e
    raise Error, "Download failed: #{e.message}"
  end

  def configure_tls(http)
    @cert_missing_issuer = nil
    http.verify_mode = OpenSSL::SSL::VERIFY_PEER
    http.cert_store = IssuerCache.cert_store
    http.verify_callback = lambda do |preverify_ok, store_context|
      @cert_missing_issuer ||= store_context.current_cert if !preverify_ok && MISSING_ISSUER_ERRORS.include?(store_context.error)
      preverify_ok
    end
  end

  def write_body(response, tempfile)
    raise Error, 'PDF is larger than 50MB' if response['content-length'].to_i > MAX_SIZE

    tempfile.truncate(0)
    tempfile.rewind
    size = 0
    response.read_body do |chunk|
      size += chunk.bytesize
      raise Error, 'PDF is larger than 50MB' if size > MAX_SIZE

      tempfile.write(chunk)
    end
    tempfile.flush
  end

  def parse_uri(url)
    uri = URI.parse(url)
    raise Error, 'URL must start with http:// or https://' unless uri.is_a?(URI::HTTP) && uri.host.present?

    uri
  rescue URI::InvalidURIError
    raise Error, 'URL is not valid'
  end

  def filename_for(response, uri)
    disposition = response['content-disposition'].to_s[/filename\*?=(?:UTF-8'')?"?([^";]+)"?/i, 1]
    name = CGI.unescape(disposition.presence || File.basename(uri.path.to_s))
    name = name.gsub(/[^\w.\- ]/, '_').strip
    name = 'consultation' if name.blank? || name == '/'
    name.downcase.end_with?('.pdf') ? name : "#{name}.pdf"
  end
end
