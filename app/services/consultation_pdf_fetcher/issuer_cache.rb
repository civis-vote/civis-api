require 'net/http'
require 'openssl'

class ConsultationPdfFetcher
  # Intermediate certificates downloaded from certificates' "CA Issuers" (AIA)
  # links, kept for the life of the process so a bulk import fetches each one
  # only once.
  #
  # Certificates added here only help build a chain. OpenSSL still requires the
  # chain to end at a self-signed root from the system trust store, and each
  # downloaded certificate must be a CA that actually signed the certificate
  # whose issuer was missing.
  module IssuerCache
    MAX_CERT_SIZE = 64.kilobytes
    TIMEOUT = 10

    @issuers = {}
    @cert_store = nil
    @mutex = Mutex.new

    class << self
      def cert_store
        @mutex.synchronize { @cert_store ||= build_store }
      end

      # Downloads the issuer of +cert+ from its CA Issuers link and caches it.
      # Returns the issuer when a new, valid one was added, otherwise nil.
      def add_issuer_of(cert)
        url = ca_issuers_url(cert)
        issuer = url && download_cert(url)
        return unless issuer && issued?(cert, by: issuer)

        @mutex.synchronize do
          return if @issuers.key?(issuer.to_der)

          @issuers[issuer.to_der] = issuer
          @cert_store = nil
        end
        issuer
      end

      def clear
        @mutex.synchronize do
          @issuers = {}
          @cert_store = nil
        end
      end

      private

      def build_store
        store = OpenSSL::X509::Store.new
        store.set_default_paths
        @issuers.each_value do |cert|
          store.add_cert(cert)
        rescue OpenSSL::X509::StoreError
          nil # already in the system store
        end
        store
      end

      def ca_issuers_url(cert)
        aia = cert.extensions.find { |ext| ext.oid == 'authorityInfoAccess' }&.value
        aia.to_s[%r{CA Issuers - URI:(https?://\S+)}, 1]
      end

      # A downloaded certificate must be an intermediate CA that signed +cert+.
      # Self-signed (root) certificates are refused: a store treats them as trust
      # anchors, so roots must only ever come from the system trust store.
      def issued?(cert, by:)
        by.subject.to_der == cert.issuer.to_der && ca?(by) && !self_signed?(by) && cert.verify(by.public_key)
      rescue OpenSSL::X509::CertificateError
        false
      end

      def self_signed?(cert)
        cert.subject.to_der == cert.issuer.to_der
      end

      def ca?(cert)
        constraints = cert.extensions.find { |ext| ext.oid == 'basicConstraints' }&.value
        constraints.to_s.include?('CA:TRUE')
      end

      def download_cert(url)
        uri = URI.parse(url)
        address = ConsultationPdfFetcher.public_address(uri.host)
        http = Net::HTTP.new(uri.host, uri.port)
        http.ipaddr = address
        http.use_ssl = uri.scheme == 'https'
        http.open_timeout = TIMEOUT
        http.read_timeout = TIMEOUT
        response = http.request_get(uri.request_uri, 'User-Agent' => USER_AGENT)
        return unless response.is_a?(Net::HTTPSuccess) && response.body.bytesize <= MAX_CERT_SIZE

        parse_cert(response.body)
      rescue StandardError
        nil
      end

      # CA Issuers links serve a DER or PEM certificate, or occasionally PKCS#7.
      def parse_cert(data)
        OpenSSL::X509::Certificate.new(data)
      rescue OpenSSL::X509::CertificateError
        parse_pkcs7(data)
      end

      def parse_pkcs7(data)
        OpenSSL::PKCS7.new(data).certificates&.first
      rescue OpenSSL::PKCS7::PKCS7Error
        nil
      end
    end
  end
end
